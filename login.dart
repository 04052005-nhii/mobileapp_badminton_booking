import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class BookingScreen extends StatefulWidget {
  final String? selectedCourtId;
  const BookingScreen({super.key, this.selectedCourtId});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final SupabaseClient client = Supabase.instance.client;

  List<Map<String, dynamic>> courts = [];
  List<String> availableSlots = [];
  Set<String> bookedSlots = {};

  final List<String> allSlots = [
    "17:00 - 18:00",
    "18:00 - 19:00",
    "19:00 - 20:00",
    "20:00 - 21:00",
    "21:00 - 22:00",
  ];

  String? selectedCourtId;
  String? selectedSlot;
  DateTime selectedDate = DateTime.now();

  bool loadingCourts = true;
  bool loadingSlots = false;
  bool bookingInProgress = false;

  @override
  void initState() {
    super.initState();
    selectedCourtId = widget.selectedCourtId;
    fetchCourts();
  }

  Future<void> fetchCourts() async {
    final data = await client
        .from('courts')
        .select('id, name, location, price_per_hour');

    setState(() {
      courts = List<Map<String, dynamic>>.from(data);
      loadingCourts = false;
    });

    if (selectedCourtId != null) {
      fetchSlots(selectedCourtId!, selectedDate);
    }
  }

  Future<void> fetchSlots(String courtId, DateTime date) async {
    setState(() {
      loadingSlots = true;
      selectedSlot = null;
      bookedSlots.clear();
      availableSlots.clear();
    });

    final res = await client
        .from('bookings')
        .select('time_slot')
        .eq('court_id', courtId)
        .eq('booking_date', DateFormat('yyyy-MM-dd').format(date))
        .neq('status', 'cancelled');

    bookedSlots = res.map<String>((e) => e['time_slot']).toSet();

    availableSlots =
        allSlots.where((slot) => !bookedSlots.contains(slot)).toList();

    setState(() {
      loadingSlots = false;
    });
  }

  Future<void> handleBooking() async {
    if (selectedCourtId == null || selectedSlot == null) return;

    setState(() => bookingInProgress = true);

    final user = client.auth.currentUser;
    if (user == null) return;

    final court =
        courts.firstWhere((c) => c['id'].toString() == selectedCourtId);

    await client.from('bookings').insert({
      'user_id': user.id,
      'court_id': selectedCourtId,
      'booking_date': DateFormat('yyyy-MM-dd').format(selectedDate),
      'time_slot': selectedSlot,
      'total_price': court['price_per_hour'],
      'status': 'pending',
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Đặt sân thành công')),
    );

    fetchSlots(selectedCourtId!, selectedDate);

    setState(() => bookingInProgress = false);
  }

  @override
  Widget build(BuildContext context) {
    final selectedCourt = courts
        .where((c) => c['id'].toString() == selectedCourtId)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Đặt sân')),
      body: loadingCourts
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  /// ================= DATE =================
                  Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: ListTile(
                      leading: const Icon(Icons.calendar_today),
                      title: Text(
                        DateFormat('dd/MM/yyyy').format(selectedDate),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 30)),
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                          if (selectedCourtId != null) {
                            fetchSlots(selectedCourtId!, picked);
                          }
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  /// ================= COURT SELECT =================
                  DropdownButtonFormField<String>(
                    value: selectedCourtId,
                    decoration: const InputDecoration(
                      labelText: 'Chọn sân',
                      border: OutlineInputBorder(),
                    ),
                    items: courts
                        .map(
                          (c) => DropdownMenuItem(
                            value: c['id'].toString(),
                            child: Text(c['name']),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      setState(() => selectedCourtId = v);
                      if (v != null) fetchSlots(v, selectedDate);
                    },
                  ),

                  const SizedBox(height: 16),

                  /// ================= COURT INFO =================
                  if (selectedCourt.isNotEmpty)
                    Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedCourt.first['name'],
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Giá: ${NumberFormat.currency(locale: 'vi', symbol: '₫').format(selectedCourt.first['price_per_hour'])} / giờ',
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  availableSlots.isNotEmpty
                                      ? Icons.check_circle
                                      : Icons.cancel,
                                  color: availableSlots.isNotEmpty
                                      ? Colors.green
                                      : Colors.red,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  availableSlots.isNotEmpty
                                      ? 'Còn khung giờ trống'
                                      : 'Hết khung giờ',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),

                  /// ================= SLOTS =================
                  if (loadingSlots)
                    const CircularProgressIndicator()
                  else
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: allSlots.map((slot) {
                        final isBooked = bookedSlots.contains(slot);
                        final isSelected = selectedSlot == slot;

                        return ChoiceChip(
                          label: Text(slot),
                          selected: isSelected,
                          selectedColor: Colors.teal,
                          disabledColor: Colors.grey.shade300,
                          labelStyle: TextStyle(
                            color: isBooked
                                ? Colors.grey
                                : isSelected
                                    ? Colors.white
                                    : Colors.black,
                          ),
                          onSelected: isBooked
                              ? null
                              : (_) =>
                                  setState(() => selectedSlot = slot),
                        );
                      }).toList(),
                    ),

                  const Spacer(),

                  /// ================= TOTAL =================
                  if (selectedSlot != null && selectedCourt.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Tổng tiền:',
                              style: TextStyle(fontSize: 16)),
                          Text(
                            NumberFormat.currency(
                                    locale: 'vi', symbol: '₫')
                                .format(
                                    selectedCourt.first['price_per_hour']),
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.teal),
                          ),
                        ],
                      ),
                    ),

                  /// ================= BUTTON =================
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed:
                          bookingInProgress ? null : handleBooking,
                      child: const Text('Đặt sân ngay'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  final SupabaseClient client = Supabase.instance.client;

  List<Map<String, dynamic>> bookings = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchBookings();
  }

  Future<void> fetchBookings() async {
    try {
      final user = client.auth.currentUser;
      if (user == null) return;

      final data = await client
          .from('bookings')
          .select('*, court:courts(*)')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      setState(() {
        bookings = List<Map<String, dynamic>>.from(data);
        loading = false;
      });
    } catch (_) {
      setState(() => loading = false);
    }
  }

  Future<void> cancelBooking(String bookingId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xác nhận hủy'),
        content: const Text('Bạn chắc chắn muốn hủy đặt sân này?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Không')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Có')),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await client
          .from('bookings')
          .update({'status': 'cancelled'}) // ✅ DUY NHẤT
          .eq('id', bookingId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã hủy đặt sân')),
      );

      fetchBookings();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi hủy đặt: $e')),
      );
    }
  }

  String statusText(String s) {
    switch (s) {
      case 'pending':
        return 'Chờ xác nhận';
      case 'approved':
      case 'confirmed':
        return 'Đã duyệt';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return s;
    }
  }

  Color statusColor(String s) {
    switch (s) {
      case 'pending':
        return Colors.orange;
      case 'approved':
      case 'confirmed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch Sử Đặt Sân'),
        backgroundColor: Colors.teal,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: bookings.length,
              itemBuilder: (context, index) {
                final b = bookings[index];
                final c = b['court'] ?? {};
                final status = b['status'] ?? '';

                return Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.teal,
                              child: Text(
                                c['name'] != null ? c['name'][0] : '?',
                                style:
                                    const TextStyle(color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                c['name'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor(status),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                statusText(status),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('📍 ${c['location'] ?? ''}'),
                        Text('📅 Ngày: ${b['booking_date']}'),
                        Text('⏰ Giờ: ${b['time_slot']}'),
                        Text('💰 ${b['total_price']}đ'),
                        if (status == 'pending')
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => cancelBooking(b['id']),
                              icon: const Icon(Icons.close,
                                  color: Colors.red),
                              label: const Text('Hủy đặt',
                                  style:
                                      TextStyle(color: Colors.red)),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

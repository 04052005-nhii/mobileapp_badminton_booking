import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'shared_charts.dart';
import 'booking_by_court_chart.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _loading = true;

  int totalBookings = 0;
  int todayBookings = 0;
  int totalCourts = 0;
  double totalRevenue = 0;

  List<String> courtIds = [];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);

    try {
      // 1️⃣ Lấy owner id
      final ownerRes = await _supabase
          .from('owners')
          .select('id')
          .eq('user_id', _supabase.auth.currentUser!.id)
          .single();
      final ownerId = ownerRes['id'] as String;

      // 2️⃣ Lấy danh sách sân của owner
      final courtsRes = await _supabase
          .from('courts')
          .select('id')
          .eq('owner_id', ownerId);
      courtIds = courtsRes.map<String>((c) => c['id'] as String).toList();
      totalCourts = courtIds.length;

      // 3️⃣ Lấy booking của sân owner
      final bookings = courtIds.isNotEmpty
          ? await _supabase
                .from('bookings')
                .select()
                .filter('court_id', 'in', courtIds)
          : [];
      totalBookings = bookings.length;

      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      todayBookings = bookings
          .where((b) => b['booking_date'] == todayStr)
          .length;

      // Chuyển total_price về double để tránh lỗi
      totalRevenue = bookings
          .where((b) => b['status'] == 'approved')
          .fold(
            0.0,
            (sum, b) => sum + (double.tryParse('${b['total_price']}') ?? 0),
          );
    } catch (e) {
      debugPrint('Error loading dashboard: $e');
    }

    setState(() => _loading = false);
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.15),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                children: [
                  const Text(
                    'Owner Dashboard',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 3,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _statCard(
                        'Tổng booking',
                        totalBookings.toString(),
                        Icons.event,
                        Colors.teal,
                      ),
                      _statCard(
                        'Booking hôm nay',
                        todayBookings.toString(),
                        Icons.today,
                        Colors.orange,
                      ),
                      _statCard(
                        'Doanh thu',
                        '${NumberFormat('#,###').format(totalRevenue)} đ',
                        Icons.attach_money,
                        Colors.green,
                      ),
                      _statCard(
                        'Số sân',
                        totalCourts.toString(),
                        Icons.sports_tennis,
                        Colors.blue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  RevenueChartShared(courtIds: courtIds),
                  const SizedBox(height: 24),
                  BookingByCourtChart(courtIds: courtIds),
                ],
              ),
      ),
    );
  }
}

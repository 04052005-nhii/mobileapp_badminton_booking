import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import 'shared_charts.dart';
import 'booking_by_court_chart.dart';
import 'admin_bookings.dart';
import 'admin_courts.dart';
import 'admin_contacts.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final SupabaseClient _supabase = Supabase.instance.client;
  bool _loading = true;

  int totalBookings = 0;
  int todayBookings = 0;
  int totalCourts = 0;
  int totalUsers = 0;
  double totalRevenue = 0;

  List<String> courtIds = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this); // 🔥 4 TAB
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    try {
      final courtsRes = await _supabase.from('courts').select('id');
      courtIds = courtsRes.map<String>((c) => c['id'] as String).toList();
      totalCourts = courtIds.length;

      final bookings = await _supabase.from('bookings').select();
      totalBookings = bookings.length;

      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      todayBookings = bookings
          .where((b) => b['booking_date'] == todayStr)
          .length;

      totalRevenue = bookings
          .where((b) => b['status'] == 'approved')
          .fold(0.0, (sum, b) => sum + (b['total_price'] ?? 0));

      final users = await _supabase.from('profiles').select('id');
      totalUsers = users.length;
    } catch (e) {
      debugPrint('❌ Error loading dashboard: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          color: Colors.teal,
          child: SafeArea(
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              tabs: const [
                Tab(text: 'Dashboard'),
                Tab(text: 'Bookings'),
                Tab(text: 'Courts'),
                Tab(text: 'Contacts'), // ✅ mới
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDashboard(),
          const AdminBookingsScreen(),
          const AdminCourtsScreen(),
          const AdminContactsScreen(), // ✅ mới
        ],
      ),
    );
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
            Expanded(
              child: Column(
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    final double cardWidth = (MediaQuery.of(context).size.width - 48) / 2;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: cardWidth,
                child: _statCard(
                  'Tổng booking',
                  '$totalBookings',
                  Icons.event,
                  Colors.teal,
                ),
              ),
              SizedBox(
                width: cardWidth,
                child: _statCard(
                  'Booking hôm nay',
                  '$todayBookings',
                  Icons.today,
                  Colors.orange,
                ),
              ),
              SizedBox(
                width: cardWidth,
                child: _statCard(
                  'Doanh thu',
                  '${NumberFormat('#,###').format(totalRevenue)} đ',
                  Icons.attach_money,
                  Colors.green,
                ),
              ),
              SizedBox(
                width: cardWidth,
                child: _statCard(
                  'Số sân',
                  '$totalCourts',
                  Icons.sports_tennis,
                  Colors.blue,
                ),
              ),
              SizedBox(
                width: cardWidth,
                child: _statCard(
                  'Người dùng',
                  '$totalUsers',
                  Icons.people,
                  Colors.purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          RevenueChartShared(courtIds: courtIds),
          const SizedBox(height: 24),
          BookingByCourtChart(courtIds: courtIds),
        ],
      ),
    );
  }
}

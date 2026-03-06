import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

/// ================== REVENUE CHART ==================
class RevenueChartShared extends StatefulWidget {
  final List<String>? courtIds;
  const RevenueChartShared({super.key, this.courtIds});

  @override
  State<RevenueChartShared> createState() => _RevenueChartSharedState();
}

class _RevenueChartSharedState extends State<RevenueChartShared> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _loading = true;

  List<BarChartGroupData> revenueBars = [];
  double maxRevenue = 0;

  @override
  void initState() {
    super.initState();
    _loadRevenue();
  }

  Future<void> _loadRevenue() async {
    setState(() => _loading = true);

    var query = _supabase.from('bookings').select();
    if (widget.courtIds != null && widget.courtIds!.isNotEmpty) {
      query = query.filter('court_id', 'in', widget.courtIds);
    }

    final bookings = await query;

    revenueBars.clear();
    maxRevenue = 0;

    for (int i = 6; i >= 0; i--) {
      final day = DateTime.now().subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(day);

      final revenue = bookings
          .where((b) =>
              b['status'] == 'approved' &&
              b['booking_date'] == dateStr)
          .fold<double>(0, (sum, b) => sum + (b['total_price'] ?? 0));

      if (revenue > maxRevenue) maxRevenue = revenue;

      revenueBars.add(
        BarChartGroupData(
          x: 6 - i,
          barRods: [
            BarChartRodData(
              toY: revenue,
              width: 16,
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Color(0xFF80CBC4),
                  Color(0xFF00897B),
                ],
              ),
            ),
          ],
        ),
      );
    }

    maxRevenue = maxRevenue == 0
        ? 100000
        : (maxRevenue / 100000).ceil() * 100000;

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return _dashboardCard(
      title: 'Doanh thu 7 ngày gần nhất',
      loading: _loading,
      child: BarChart(
        BarChartData(
          maxY: maxRevenue,
          alignment: BarChartAlignment.spaceBetween,
          groupsSpace: 14,
          barGroups: revenueBars,

          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                interval: maxRevenue / 4,
                getTitlesWidget: (value, _) => Text(
                  NumberFormat.compact(locale: 'vi').format(value),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  final day = DateTime.now()
                      .subtract(Duration(days: 6 - value.toInt()));
                  return Text(
                    DateFormat('dd/MM').format(day),
                    style: const TextStyle(fontSize: 10),
                  );
                },
              ),
            ),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),

          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxRevenue / 4,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Colors.grey.withOpacity(0.15),
              strokeWidth: 1,
            ),
          ),

          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}

/// ================== BOOKING BY COURT ==================
class BookingByCourtChartShared extends StatefulWidget {
  final List<String>? courtIds;
  const BookingByCourtChartShared({super.key, this.courtIds});

  @override
  State<BookingByCourtChartShared> createState() =>
      _BookingByCourtChartSharedState();
}

class _BookingByCourtChartSharedState
    extends State<BookingByCourtChartShared> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _loading = true;

  List<BarChartGroupData> courtBars = [];
  List<String> courtNames = [];
  double maxY = 0;

  @override
  void initState() {
    super.initState();
    _loadBookingByCourt();
  }

  Future<void> _loadBookingByCourt() async {
    setState(() => _loading = true);

    var courtsQuery = _supabase.from('courts').select('id,name');
    if (widget.courtIds != null && widget.courtIds!.isNotEmpty) {
      courtsQuery = courtsQuery.filter('id', 'in', widget.courtIds);
    }
    final courts = await courtsQuery;

    final courtMap = {
      for (var c in courts) c['id'] as String: c['name'] as String,
    };

    var bookingsQuery = _supabase
        .from('bookings')
        .select('court_id')
        .eq('status', 'approved');

    if (widget.courtIds != null && widget.courtIds!.isNotEmpty) {
      bookingsQuery =
          bookingsQuery.filter('court_id', 'in', widget.courtIds);
    }

    final bookings = await bookingsQuery;

    final Map<String, int> bookingCount = {};
    for (var b in bookings) {
      final name = courtMap[b['court_id']];
      if (name != null) {
        bookingCount[name] = (bookingCount[name] ?? 0) + 1;
      }
    }

    courtBars.clear();
    courtNames = bookingCount.keys.toList();
    maxY = 0;

    for (int i = 0; i < courtNames.length; i++) {
      final count = bookingCount[courtNames[i]]!;
      if (count > maxY) maxY = count.toDouble();

      courtBars.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: count.toDouble(),
              width: 16,
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Color(0xFF90CAF9),
                  Color(0xFF1565C0),
                ],
              ),
            ),
          ],
        ),
      );
    }

    maxY = maxY == 0 ? 5 : maxY + 1;
    setState(() => _loading = false);
  }

  String shortName(String name) =>
      name.length > 12 ? '${name.substring(0, 12)}…' : name;

  @override
  Widget build(BuildContext context) {
    return _dashboardCard(
      title: 'Số booking theo sân',
      loading: _loading,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceBetween,
          groupsSpace: 14,
          barGroups: courtBars,

          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (v, _) => Text(
                  v.toInt().toString(),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 56,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= courtNames.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    space: 6,
                    child: Transform.rotate(
                      angle: -0.9,
                      child: Text(
                        shortName(courtNames[i]),
                        style: const TextStyle(fontSize: 9),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  );
                },
              ),
            ),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),

          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 1,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Colors.grey.withOpacity(0.15),
              strokeWidth: 1,
            ),
          ),

          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}

/// ================== CARD UI CHUNG ==================
Widget _dashboardCard({
  required String title,
  required bool loading,
  required Widget child,
}) {
  return Card(
    elevation: 4,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: loading
          ? const SizedBox(
              height: 220,
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(height: 240, child: child),
              ],
            ),
    ),
  );
}

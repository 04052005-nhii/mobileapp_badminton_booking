import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class RevenueChart extends StatefulWidget {
  const RevenueChart({super.key});

  @override
  State<RevenueChart> createState() => _RevenueChartState();
}

class _RevenueChartState extends State<RevenueChart> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _loading = true;

  List<BarChartGroupData> revenueBars = [];
  double maxRevenue = 0;

  @override
  void initState() {
    super.initState();
    _loadRevenueData();
  }

  Future<void> _loadRevenueData() async {
    setState(() => _loading = true);

    final bookings = await _supabase.from('bookings').select();

    revenueBars.clear();
    maxRevenue = 0;

    for (int i = 6; i >= 0; i--) {
      final day = DateTime.now().subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(day);

      final revenue = bookings
          .where(
            (b) => b['status'] == 'approved' && b['booking_date'] == dateStr,
          )
          .fold<double>(0, (sum, b) => sum + (b['total_price'] ?? 0));

      if (revenue > maxRevenue) maxRevenue = revenue;

      revenueBars.add(
        BarChartGroupData(
          x: 6 - i,
          barRods: [
            BarChartRodData(
              toY: revenue,
              width: 14,
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xFF80CBC4), Color(0xFF00796B)],
              ),
            ),
          ],
        ),
      );
    }

    // Làm tròn trục Y cho đẹp
    maxRevenue = maxRevenue == 0
        ? 100000
        : (maxRevenue / 100000).ceil() * 100000;

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: _loading
            ? const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Doanh thu 7 ngày gần nhất',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 260,
                    child: BarChart(
                      BarChartData(
                        maxY: maxRevenue,
                        alignment: BarChartAlignment.spaceBetween,
                        groupsSpace: 14,
                        barGroups: revenueBars,

                        /// ===== TITLES =====
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 52,
                              interval: maxRevenue / 4,
                              getTitlesWidget: (value, _) => Text(
                                NumberFormat.compact(
                                  locale: 'vi',
                                ).format(value),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, _) {
                                final day = DateTime.now().subtract(
                                  Duration(days: 6 - value.toInt()),
                                );
                                return Text(
                                  DateFormat('dd/MM').format(day),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.black87,
                                  ),
                                );
                              },
                            ),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),

                        /// ===== GRID =====
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: maxRevenue / 4,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.grey.withOpacity(0.15),
                            strokeWidth: 1,
                          ),
                        ),

                        borderData: FlBorderData(show: false),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

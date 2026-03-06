import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';

class BookingByCourtChart extends StatefulWidget {
  const BookingByCourtChart({super.key, required List<String> courtIds});

  @override
  State<BookingByCourtChart> createState() => _BookingByCourtChartState();
}

class _BookingByCourtChartState extends State<BookingByCourtChart> {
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

    final bookings = await _supabase
        .from('bookings')
        .select('court_id')
        .eq('status', 'approved');

    final courts = await _supabase.from('courts').select('id, name');

    final Map<String, String> courtMap = {
      for (var c in courts) c['id'] as String: c['name'] as String,
    };

    final Map<String, int> bookingCount = {};
    for (var b in bookings) {
      final courtName = courtMap[b['court_id']];
      if (courtName != null) {
        bookingCount[courtName] = (bookingCount[courtName] ?? 0) + 1;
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
              width: 14,
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xFF90CAF9), Color(0xFF1565C0)],
              ),
            ),
          ],
        ),
      );
    }

    maxY = maxY == 0 ? 5 : maxY + 1;
    setState(() => _loading = false);
  }

  /// ✂️ Rút gọn tên sân (đồng bộ style chart doanh thu)
  String shortName(String name) {
    return name.length > 12 ? '${name.substring(0, 12)}…' : name;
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
                    'Số booking theo sân',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 260,
                    child: BarChart(
                      BarChartData(
                        maxY: maxY,
                        alignment: BarChartAlignment.spaceBetween,
                        groupsSpace: 14,
                        barGroups: courtBars,

                        /// ===== TITLES =====
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 32,
                              interval: 1,
                              getTitlesWidget: (value, _) => Text(
                                value.toInt().toString(),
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
                              reservedSize: 60,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= courtNames.length) {
                                  return const SizedBox.shrink();
                                }

                                return SideTitleWidget(
                                  axisSide: meta.axisSide,
                                  space: 6,
                                  child: Transform.rotate(
                                    angle: -0.9, // ~50°
                                    child: Text(
                                      shortName(courtNames[index]),
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                    ),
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
                          horizontalInterval: 1,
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

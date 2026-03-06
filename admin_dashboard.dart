import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _bookings = [];

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _supabase
          .from('bookings')
          .select('''
            id,
            user_id,
            booking_date,
            time_slot,
            total_price,
            status,
            created_at,
            courts (
              name
            )
          ''')
          .order('created_at', ascending: false);

      setState(() {
        _bookings = List<Map<String, dynamic>>.from(data);
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  String formatDate(String date) {
    final d = DateTime.parse(date);
    return '${d.day}/${d.month}/${d.year}';
  }


  Future<void> _updateStatus(
      String id,
      String status,
      String userId,
      String courtName,
      String bookingDate,
      String timeSlot,
      ) async {
    try {
      // 1. Update booking status
      await _supabase
          .from('bookings')
          .update({'status': status})
          .eq('id', id);

      // 2. Insert notification
      await _supabase.from('notifications').insert({
        'user_id': userId,
        'title': status == 'approved'
            ? 'Đặt sân thành công'
            : 'Đặt sân bị hủy',
        'body': status == 'approved'
            ? 'Sân $courtName '
            'Ngày: ${formatDate(bookingDate)} '
            'Giờ: $timeSlot đã được admin duyệt.'
            : 'Đặt sân $courtName đã bị hủy.'
            'Ngày: ${formatDate(bookingDate)} '
            'Giờ: $timeSlot',
        'is_read': false,
      });

      _fetchBookings();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể cập nhật: $e')),
      );
    }
  }


  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
      case 'confirmed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String _statusText(String status) {
    switch (status) {
      case 'approved':
      case 'confirmed':
        return 'Đã duyệt';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return 'Chờ xác nhận';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Quản lý đặt sân'),
        backgroundColor: Colors.teal,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _buildError()
                : _bookings.isEmpty
                    ? const Center(child: Text('Chưa có booking nào'))
                    : RefreshIndicator(
                        onRefresh: _fetchBookings,
                        child: ListView.separated(
                          itemCount: _bookings.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, index) {
                            if (index == 0) {
                              return Text(
                                'Tổng booking: ${_bookings.length}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16),
                              );
                            }

                            final b = _bookings[index - 1];
                            final court = b['courts'];
                            final status = b['status'];

                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.event, size: 28),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            court?['name'] ?? 'Sân không xác định',
                                            style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                              'Ngày: ${b['booking_date']} • ${b['time_slot']}'),
                                          Text('Giá: ${b['total_price']} đ'),
                                          Text('Tạo lúc: ${b['created_at']}'),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      children: [
                                        Chip(
                                          label: Text(
                                            _statusText(status),
                                            style:
                                                const TextStyle(color: Colors.white),
                                          ),
                                          backgroundColor: _statusColor(status),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.check_circle,
                                                  color: Colors.green),
                                              onPressed: status == 'approved'
                                                  ? null
                                                  : () => _updateStatus(
                                                b['id'],
                                                'approved',
                                                b['user_id'],
                                                court?['name'] ?? '',
                                                b['booking_date'],
                                                b['time_slot'],
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.cancel,
                                                  color: Colors.red),
                                              onPressed: status == 'cancelled'
                                                  ? null
                                                  : () => _updateStatus(
                                                      b['id'], 'cancelled',
                                                      b['user_id'],
                                                      court?['name'] ?? '',
                                                      b['booking_date'],
                                                      b['time_slot'],
                                                      ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error, color: Colors.red, size: 48),
          const SizedBox(height: 8),
          Text(
            'Lỗi khi tải booking:\n$_error',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _fetchBookings,
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }
}

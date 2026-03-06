import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookingDetailScreen extends StatefulWidget {
  final Map<String, dynamic> booking;
  const BookingDetailScreen({super.key, required this.booking});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  bool isCancelling = false;

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled': // ✅ FIX
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> cancelBooking() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xác nhận hủy'),
        content: const Text('Bạn có chắc muốn hủy booking này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Không'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Có'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => isCancelling = true);

    try {
      await supabase
          .from('bookings')
          .update({'status': 'cancelled'}) // ✅ FIX
          .eq('id', widget.booking['id']);

      setState(() {
        widget.booking['status'] = 'cancelled';
        isCancelling = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã hủy booking')),
      );

      Navigator.pop(context, 'cancelled');
    } catch (e) {
      setState(() => isCancelling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi khi hủy booking: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final court = widget.booking['court'] ?? {};
    final status = widget.booking['status'] ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết booking')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              court['name'] ?? 'Sân không xác định',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text('Ngày: ${widget.booking['booking_date']}'),
            Text('Khung giờ: ${widget.booking['time_slot']}'),
            Text('Tổng tiền: ${widget.booking['total_price']}'),
            Text(
              'Trạng thái: $status',
              style: TextStyle(
                color: _getStatusColor(status),
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            if (status != 'cancelled')
              ElevatedButton(
                onPressed: isCancelling ? null : cancelBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: isCancelling
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Hủy booking'),
              ),
          ],
        ),
      ),
    );
  }
}

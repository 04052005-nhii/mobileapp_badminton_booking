import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'booking_screen.dart';

// Màn hình hiển thị chi tiết một sân dựa vào courtId
class CourtDetailScreen extends StatefulWidget {
  final String courtId; // Nhận ID sân từ màn hình trước

  const CourtDetailScreen({super.key, required this.courtId});

  @override
  State<CourtDetailScreen> createState() => _CourtDetailScreenState();
}

class _CourtDetailScreenState extends State<CourtDetailScreen> {
  final client = Supabase.instance.client;      // Lấy supabase client
  Map<String, dynamic>? court;                  // Lưu thông tin sân
  bool loading = true;                          // Trạng thái loading

  @override
  void initState() {
    super.initState();
    fetchCourtDetail();                         // Tải chi tiết sân khi mở màn hình
  }

  // ===========================
  // LẤY THÔNG TIN SÂN TỪ SUPABASE
  // ===========================
  Future<void> fetchCourtDetail() async {
    try {
      final data = await client
          .from('courts')                        // Truy vấn bảng courts
          .select('*')                           // Lấy toàn bộ cột
          .eq('id', widget.courtId)              // Điều kiện khớp id
          .maybeSingle();                        // Trả về 1 bản ghi hoặc null

      setState(() {
        court = data;                            // Lưu dữ liệu vào biến
        loading = false;                         // Tắt loading
      });
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi tải chi tiết sân: $e')));
    }
  }

  // ===========================
  // MỞ MÀN HÌNH BOOKING
  // ===========================
  void _openBooking() async {
    if (court == null) return;                   // Không mở nếu chưa có dữ liệu

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScreen(
          selectedCourtId: court!['id'].toString(), // Truyền id sân sang màn booking
        ),
      ),
    );

    // Nếu màn Booking trả về true → báo thành công
    if (result == true) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Booking thành công!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết sân'),
        backgroundColor: Colors.teal,
      ),

      // Trạng thái loading
      body: loading
          ? const Center(child: CircularProgressIndicator())

      // Không có dữ liệu
          : court == null
          ? const Center(child: Text("Không tìm thấy sân"))

      // Có dữ liệu → hiển thị giao diện
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ảnh sân (nếu có)
            if (court!['image_url'] != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  court!['image_url'],    // URL ảnh
                  width: double.infinity, // Chiếm full chiều ngang
                  height: 220,
                  fit: BoxFit.cover,      // Crop ảnh cho đẹp
                ),
              ),

            const SizedBox(height: 16),

            // Tên sân
            Text(
              court!['name'] ?? '',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            // Vị trí sân
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    court!['location'] ?? '',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Giá tiền
            Row(
              children: [
                const Icon(Icons.attach_money, color: Colors.teal),
                const SizedBox(width: 6),
                Text(
                  "${court!['price_per_hour']} VNĐ / giờ", // Interpolation
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Mô tả sân
            const Text(
              "Mô tả:",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              court!['description'] ?? 'Chưa có mô tả.',
              style: const TextStyle(fontSize: 16),
            ),

            const SizedBox(height: 30),

            // Nút Đặt sân
            ElevatedButton.icon(
              onPressed: _openBooking,      // Mở màn booking
              icon: const Icon(Icons.calendar_today),
              label: const Text(
                'Đặt Sân Ngay',
                style: TextStyle(fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: Colors.teal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

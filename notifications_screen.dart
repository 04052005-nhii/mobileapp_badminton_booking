import 'package:flutter/material.dart';

void main() {
  runApp(const BadmintonContactApp());
}

class BadmintonContactApp extends StatelessWidget {
  const BadmintonContactApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trang Liên Hệ Đặt Sân Cầu Lông',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        // Sử dụng một màu sắc phù hợp với cầu lông (ví dụ: xanh dương hoặc cam)
      ),
      home: const ContactPage(),
    );
  }
}

class ContactPage extends StatefulWidget {
  const ContactPage({super.key});

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  // Key để quản lý trạng thái của Form
  final _formKey = GlobalKey<FormState>();

  // Controllers để lấy dữ liệu từ TextField
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  // Hàm xử lý khi nhấn nút Gửi
  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      // Dữ liệu hợp lệ, thực hiện gửi (ví dụ: in ra console)
      print('--- Dữ liệu Liên hệ Đã Gửi ---');
      print('Tên: ${_nameController.text}');
      print('Email: ${_emailController.text}');
      print('Nội dung: ${_messageController.text}');

      // Hiển thị thông báo thành công
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Yêu cầu của bạn đã được gửi thành công!'),
          backgroundColor: Colors.green,
        ),
      );

      // Xóa các trường sau khi gửi
      _nameController.clear();
      _emailController.clear();
      _messageController.clear();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Kích thước màn hình hiện tại
    final screenWidth = MediaQuery.of(context).size.width;
    // Đặt chiều rộng tối đa cho form trên màn hình lớn (web)
    final formWidth = screenWidth > 800 ? 600.0 : screenWidth * 0.9;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Liên Hệ - Đặt Sân Cầu Lông'),
        backgroundColor: Colors.indigo, // Màu chủ đạo
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // Giới hạn chiều rộng của nội dung
              Container(
                width: formWidth,
                padding: const EdgeInsets.all(24.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gửi Yêu Cầu Hỗ Trợ',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // FORM LIÊN HỆ
                    Form(
                      key: _formKey,
                      child: Column(
                        children: <Widget>[
                          // Trường Tên
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Tên của bạn',
                              hintText: 'Nhập tên đầy đủ',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.person),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Vui lòng nhập tên';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Trường Email
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              hintText: 'Nhập email hợp lệ',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.email),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Vui lòng nhập email';
                              }
                              // Biểu thức chính quy đơn giản để kiểm tra định dạng email
                              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                                return 'Email không hợp lệ';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Trường Nội dung
                          TextFormField(
                            controller: _messageController,
                            maxLines: 5,
                            decoration: const InputDecoration(
                              labelText: 'Nội dung tin nhắn',
                              hintText: 'Bạn cần hỗ trợ gì về việc đặt sân?',
                              border: OutlineInputBorder(),
                              alignLabelWithHint: true,
                              prefixIcon: Padding(
                                padding: EdgeInsets.only(bottom: 80, left: 0),
                                child: Icon(Icons.message),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Vui lòng nhập nội dung tin nhắn';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),

                          // Nút Gửi
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: _submitForm,
                              icon: const Icon(Icons.send),
                              label: const Text(
                                'GỬI YÊU CẦU',
                                style: TextStyle(fontSize: 18),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.indigo,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              // THÔNG TIN LIÊN HỆ TĨNH
              Container(
                width: formWidth,
                padding: const EdgeInsets.all(24.0),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: Colors.indigo.shade100),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hoặc Liên Hệ Trực Tiếp',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Divider(height: 30, thickness: 1),
                    ListTile(
                      leading: Icon(Icons.location_on, color: Colors.indigo),
                      title: Text('Địa chỉ Trụ sở'),
                      subtitle: Text('Số 123, Đường Cầu Lông, Quận Tân Bình, TP.HCM'),
                    ),
                    ListTile(
                      leading: Icon(Icons.phone, color: Colors.indigo),
                      title: Text('Số Điện Thoại Hỗ Trợ'),
                      subtitle: Text('0987-654-321 (Hoạt động 24/7)'),
                    ),
                    ListTile(
                      leading: Icon(Icons.alternate_email, color: Colors.indigo),
                      title: Text('Email Hỗ Trợ Khách Hàng'),
                      subtitle: Text('hotro@datsancaulong.vn'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
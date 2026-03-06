import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final SupabaseClient client = Supabase.instance.client;

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  bool _loading = false;
  bool _loadingContacts = true;
  List<dynamic> _myContacts = [];

  @override
  void initState() {
    super.initState();
    _loadMyContacts();
  }

  // ================= LOAD USER CONTACTS =================
  Future<void> _loadMyContacts() async {
    try {
      final user = client.auth.currentUser;
      if (user == null) return;

      final res = await client
          .from('contacts')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      _myContacts = res;
    } catch (e) {
      debugPrint('❌ Load contacts error: $e');
    } finally {
      if (mounted) {
        setState(() => _loadingContacts = false);
      }
    }
  }

  // ================= SUBMIT =================
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final user = client.auth.currentUser;

      await client.from('contacts').insert({
        'user_id': user?.id,
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'message': _messageController.text.trim(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('✅ Gửi liên hệ thành công')));

      _nameController.clear();
      _emailController.clear();
      _messageController.clear();

      _loadMyContacts();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ Lỗi: $e')));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Liên hệ hỗ trợ'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ================= FORM =================
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gửi yêu cầu hỗ trợ',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),

                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Họ và tên',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Vui lòng nhập tên' : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Vui lòng nhập email';
                          }
                          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v)) {
                            return 'Email không hợp lệ';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // ================= MESSAGE (FIX TIẾNG VIỆT) =================
                      TextFormField(
                        controller: _messageController,

                        // 🔥 FIX GÕ TIẾNG VIỆT
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        maxLines: null,
                        minLines: 4,
                        enableInteractiveSelection: true,
                        enableSuggestions: true,
                        autocorrect: true,
                        textCapitalization: TextCapitalization.sentences,

                        decoration: const InputDecoration(
                          labelText: 'Nội dung liên hệ',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.message),
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v == null || v.isEmpty
                            ? 'Vui lòng nhập nội dung'
                            : null,
                      ),

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _submitForm,
                          child: Text(
                            _loading ? 'Đang gửi...' : 'Gửi liên hệ',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),

            // ================= HISTORY =================
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Liên hệ đã gửi',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),

            if (_loadingContacts)
              const CircularProgressIndicator()
            else if (_myContacts.isEmpty)
              const Text('Bạn chưa gửi liên hệ nào')
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _myContacts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final c = _myContacts[index];
                  final replied = c['admin_reply'] != null;

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                replied
                                    ? Icons.mark_email_read
                                    : Icons.mark_email_unread,
                                color: replied ? Colors.green : Colors.orange,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                replied ? 'Đã có phản hồi' : 'Chưa có phản hồi',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: replied ? Colors.green : Colors.orange,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                DateFormat(
                                  'dd/MM/yyyy',
                                ).format(DateTime.parse(c['created_at'])),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('📩 ${c['message']}'),

                          if (replied) ...[
                            const Divider(height: 24),
                            const Text(
                              'Phản hồi từ Admin:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.teal,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(c['admin_reply']),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

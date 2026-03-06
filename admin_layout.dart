import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class AdminContactsScreen extends StatefulWidget {
  const AdminContactsScreen({super.key});

  @override
  State<AdminContactsScreen> createState() => _AdminContactsScreenState();
}

class _AdminContactsScreenState extends State<AdminContactsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _loading = true;
  List<dynamic> _contacts = [];

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  // =========================
  // LOAD CONTACTS
  // =========================
  Future<void> _loadContacts() async {
    setState(() => _loading = true);
    try {
      final res = await _supabase
          .from('contacts')
          .select()
          .order('created_at', ascending: false);

      _contacts = res;
    } catch (e) {
      debugPrint('❌ Load contacts error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // =========================
  // REPLY + SEND NOTIFICATION
  // =========================
  void _showReplyDialog(Map contact) {
    final controller = TextEditingController(
      text: contact['admin_reply'] ?? '',
    );

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Phản hồi người dùng'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Nhập nội dung phản hồi...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            child: const Text('Gửi phản hồi'),
            onPressed: () async {
              final reply = controller.text.trim();
              if (reply.isEmpty) return;

              try {
                // 1️⃣ UPDATE CONTACT
                await _supabase
                    .from('contacts')
                    .update({
                      'admin_reply': reply,
                      'replied_at': DateTime.now().toIso8601String(),
                    })
                    .eq('id', contact['id']);

                // 2️⃣ INSERT NOTIFICATION FOR USER
                final userId = contact['user_id'];
                if (userId != null) {
                  await _supabase.from('notifications').insert({
                    'user_id': userId,
                    'title': 'Phản hồi từ Admin',
                    'body': reply,
                    'is_read': false,
                    'created_at': DateTime.now().toIso8601String(),
                  });
                }

                if (!mounted) return;

                Navigator.pop(context);
                _loadContacts();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Đã gửi phản hồi & thông báo'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                debugPrint('❌ Reply error: $e');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('❌ Lỗi gửi phản hồi: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  // =========================
  // UI
  // =========================
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_contacts.isEmpty) {
      return const Center(child: Text('Chưa có liên hệ nào'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _contacts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final c = _contacts[index];
        final bool replied = c['admin_reply'] != null;

        return Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: replied ? Colors.green : Colors.orange,
                      child: Icon(
                        replied ? Icons.check : Icons.mark_email_unread,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        c['name'] ?? 'Không tên',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      DateFormat(
                        'dd/MM/yyyy',
                      ).format(DateTime.parse(c['created_at'])),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                Text('📧 ${c['email']}'),
                const SizedBox(height: 6),
                Text(c['message'] ?? ''),

                if (replied) ...[
                  const Divider(height: 20),
                  const Text(
                    'Phản hồi của Admin:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(c['admin_reply']),
                ],

                const SizedBox(height: 12),

                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.reply),
                    label: Text(replied ? 'Sửa phản hồi' : 'Phản hồi'),
                    onPressed: () => _showReplyDialog(c),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

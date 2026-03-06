import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminCourtsScreen extends StatefulWidget {
  const AdminCourtsScreen({super.key});

  @override
  State<AdminCourtsScreen> createState() => _AdminCourtsScreenState();
}

class _AdminCourtsScreenState extends State<AdminCourtsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _loading = true;
  String? _error;
  List<dynamic> _courts = [];

  @override
  void initState() {
    super.initState();
    _fetchCourts();
  }

  Future<void> _fetchCourts() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _supabase
          .from('courts')
          .select()
          .order('created_at', ascending: false);

      setState(() => _courts = data as List<dynamic>);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _deleteCourt(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xóa sân'),
        content: const Text('Bạn có chắc chắn muốn xóa sân này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _supabase.from('courts').delete().eq('id', id);
      _fetchCourts();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xóa sân: $e')),
      );
    }
  }

  void _openCourtForm({Map<String, dynamic>? court}) {
    showDialog(
      context: context,
      builder: (_) => CourtFormDialog(court: court, onSaved: _fetchCourts),
    );
  }

  // =========================
  // UI
  // =========================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Quản lý sân',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openCourtForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm sân'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // CONTENT
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _buildError()
                      : _courts.isEmpty
                          ? const Center(child: Text('Chưa có sân nào'))
                          : _buildList(),
            ),
          ],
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
            'Lỗi khi tải sân:\n$_error',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _fetchCourts,
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return ListView.separated(
      itemCount: _courts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final c = _courts[index];

        return Card(
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: c['image_url'] != null && c['image_url'].toString().isNotEmpty
                  ? Image.network(
                      c['image_url'],
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imageFallback(),
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const SizedBox(
                          width: 56,
                          height: 56,
                          child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      },
                    )
                  : _imageFallback(),
            ),
            title: Text(c['name'] ?? 'N/A'),
            subtitle: Text(
              '${c['location'] ?? 'N/A'} • ${c['price_per_hour'] ?? 0} đ/giờ',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => _openCourtForm(court: c),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteCourt(c['id']),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _imageFallback() {
    return Container(
      width: 56,
      height: 56,
      color: Colors.grey[300],
      child: const Icon(Icons.image_not_supported, color: Colors.grey),
    );
  }
}

/* ================= COURT FORM ================= */

class CourtFormDialog extends StatefulWidget {
  final Map<String, dynamic>? court;
  final VoidCallback onSaved;

  const CourtFormDialog({super.key, this.court, required this.onSaved});

  @override
  State<CourtFormDialog> createState() => _CourtFormDialogState();
}

class _CourtFormDialogState extends State<CourtFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseClient _supabase = Supabase.instance.client;

  late TextEditingController _name;
  late TextEditingController _location;
  late TextEditingController _price;
  late TextEditingController _description;
  late TextEditingController _imageUrl;
  late TextEditingController _openTime;
  late TextEditingController _closeTime;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.court;

    _name = TextEditingController(text: c?['name'] ?? '');
    _location = TextEditingController(text: c?['location'] ?? '');
    _price =
        TextEditingController(text: c?['price_per_hour']?.toString() ?? '');
    _description = TextEditingController(text: c?['description'] ?? '');
    _imageUrl = TextEditingController(text: c?['image_url'] ?? '');
    _openTime = TextEditingController(text: c?['open_time'] ?? '06:00');
    _closeTime = TextEditingController(text: c?['close_time'] ?? '22:00');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final userId = _supabase.auth.currentUser!.id;

      final data = {
        'name': _name.text.trim(),
        'location': _location.text.trim(),
        'price_per_hour': int.tryParse(_price.text) ?? 0,
        'description': _description.text.trim(),
        'image_url': _imageUrl.text.trim(),
        'open_time': _openTime.text.trim(),
        'close_time': _closeTime.text.trim(),
        'owner_id': userId,
      };

      if (widget.court == null) {
        await _supabase.from('courts').insert(data);
      } else {
        await _supabase
            .from('courts')
            .update(data)
            .eq('id', widget.court!['id']);
      }

      widget.onSaved();
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể lưu sân: $e')),
      );
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.court == null ? 'Thêm sân' : 'Sửa sân'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _input(_name, 'Tên sân'),
                _input(_location, 'Địa điểm'),
                _input(_price, 'Giá / giờ', isNumber: true),
                _input(_imageUrl, 'Image URL'),
                _input(_openTime, 'Giờ mở'),
                _input(_closeTime, 'Giờ đóng'),
                _input(_description, 'Mô tả', maxLines: 3),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: const Text('Lưu'),
        ),
      ],
    );
  }

  Widget _input(
    TextEditingController c,
    String label, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLines: maxLines,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) => v == null || v.isEmpty ? 'Không được để trống' : null,
      ),
    );
  }
}

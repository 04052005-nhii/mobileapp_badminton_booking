import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_dashboard.dart';
import 'admin_users.dart';
import 'admin_courts.dart';
import 'admin_bookings.dart';
import 'admin_contacts.dart'; // ✅ CONTACT ADMIN

class AdminLayout extends StatefulWidget {
  const AdminLayout({super.key});

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  int _selectedIndex = 0;

  final SupabaseClient _supabase = Supabase.instance.client;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();

    _screens = const [
      AdminDashboard(),       // index 0
      AdminCourtsScreen(),    // index 1
      AdminBookingsScreen(),  // index 2
      AdminContactsScreen(),  // index 3 ✅ CONTACT
      AdminUsersScreen(),     // index 4
    ];
  }

  Future<void> _logout() async {
    await _supabase.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/login',
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // =========================
      // DRAWER
      // =========================
      drawer: Drawer(
        child: Column(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.teal),
              child: Row(
                children: const [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.admin_panel_settings,
                      color: Colors.teal,
                      size: 30,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'ADMIN PANEL',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            _drawerItem(Icons.dashboard, 'Dashboard', 0),
            _drawerItem(Icons.sports_tennis, 'Courts', 1),
            _drawerItem(Icons.event, 'Bookings', 2),
            _drawerItem(Icons.mail, 'Contacts', 3), // ✅ CONTACT
            _drawerItem(Icons.people, 'Users', 4),

            const Spacer(),

            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Đăng xuất'),
              onTap: _logout,
            ),
          ],
        ),
      ),

      // =========================
      // APPBAR
      // =========================
      appBar: AppBar(
        title: const Text('Admin Panel'),
        backgroundColor: Colors.teal,
      ),

      // =========================
      // BODY
      // =========================
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
    );
  }

  // =========================
  // DRAWER ITEM
  // =========================
  Widget _drawerItem(IconData icon, String title, int index) {
    final isSelected = _selectedIndex == index;

    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? Colors.teal : Colors.grey,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.teal : Colors.black,
        ),
      ),
      selected: isSelected,
      onTap: () {
        setState(() => _selectedIndex = index);
        Navigator.pop(context); // đóng drawer
      },
    );
  }
}

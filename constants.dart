import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import 'booking_screen.dart';
import 'profile.dart';
import 'booking_history_screen.dart';
import 'notifications_screen.dart';
import 'contact_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseClient client = Supabase.instance.client;

  int _currentIndex = 0;
  int _unreadNotifications = 0;

  List<Map<String, dynamic>> _courts = [];
  bool _loadingCourts = true;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final PageController _bannerController = PageController(
    viewportFraction: 0.9,
  );

  final List<String> _bannerImages = [
    'https://picsum.photos/600/250?random=1',
    'https://picsum.photos/600/250?random=2',
    'https://picsum.photos/600/250?random=3',
  ];

  Map<String, List<String>> _courtAvailableSlots = {};

  @override
  void initState() {
    super.initState();
    fetchCourts();
    _loadUnreadNotifications();
  }

  // ================= NOTIFICATIONS =================
  Future<void> _loadUnreadNotifications() async {
    final user = client.auth.currentUser;
    if (user == null) return;

    final data = await client
        .from('notifications')
        .select('id')
        .eq('user_id', user.id)
        .eq('is_read', false);

    setState(() => _unreadNotifications = data.length);
  }

  // ================= DATA =================
  Future<void> fetchCourts() async {
    final data = await client
        .from('courts')
        .select('id, name, location, image_url, price_per_hour')
        .order('created_at', ascending: false);

    _courts = List<Map<String, dynamic>>.from(data);
    setState(() => _loadingCourts = false);

    for (var court in _courts) {
      fetchAvailableSlots(court['id'].toString());
    }
  }

  Future<void> fetchAvailableSlots(String courtId) async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final allSlots = [
      "17:00 - 18:00",
      "18:00 - 19:00",
      "19:00 - 20:00",
      "20:00 - 21:00",
      "21:00 - 22:00",
    ];

    final booked = await client
        .from('bookings')
        .select('time_slot')
        .eq('court_id', courtId)
        .eq('booking_date', today)
        .neq('status', 'cancelled');

    final bookedSlots = booked.map((e) => e['time_slot']).toSet();

    setState(() {
      _courtAvailableSlots[courtId] = allSlots
          .where((s) => !bookedSlots.contains(s))
          .toList();
    });
  }

  // ================= BUILD =================
  @override
  Widget build(BuildContext context) {
    final filteredCourts = _courts.where((c) {
      final name = c['name']?.toString().toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: _currentIndex == 0 ? _buildSearchBar() : null,
        actions: _currentIndex == 0
            ? [
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.notifications,
                        color: Colors.black87,
                      ),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        );
                        _loadUnreadNotifications();
                      },
                    ),
                    if (_unreadNotifications > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: CircleAvatar(
                          radius: 8,
                          backgroundColor: Colors.red,
                          child: Text(
                            '$_unreadNotifications',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.history, color: Colors.black87),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BookingHistoryScreen(),
                      ),
                    );
                  },
                ),
              ]
            : null,
      ),

      // ================= BODY =================
      body: _currentIndex == 0
          ? _buildHomeTab(filteredCourts)
          : _currentIndex == 1
          ? const BookingScreen()
          : _currentIndex == 2
          ? const ContactScreen()
          : const ProfileScreen(),

      // ================= BOTTOM NAV =================
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        selectedItemColor: Colors.teal,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Trang Chủ'),
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_basketball),
            label: 'Đặt Sân',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.support_agent),
            label: 'Liên hệ',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Hồ Sơ'),
        ],
      ),
    );
  }

  // ================= UI =================
  Widget _buildSearchBar() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(25),
      ),
      child: TextField(
        controller: _searchController,
        decoration: const InputDecoration(
          hintText: 'Tìm kiếm sân',
          border: InputBorder.none,
          icon: Icon(Icons.search),
        ),
        onChanged: (v) => setState(() => _searchQuery = v),
      ),
    );
  }

  Widget _buildHomeTab(List<Map<String, dynamic>> courts) {
    if (_loadingCourts) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        const SizedBox(height: 12),

        // Banner
        SizedBox(
          height: 170,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: _bannerImages.length,
            itemBuilder: (_, i) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                image: DecorationImage(
                  image: NetworkImage(_bannerImages[i]),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        ...courts.map((c) => _buildCourtCard(c)).toList(),
      ],
    );
  }

  Widget _buildCourtCard(Map<String, dynamic> court) {
    final courtId = court['id'].toString();
    final availableSlots = _courtAvailableSlots[courtId] ?? [];
    final isAvailable = availableSlots.isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      elevation: 5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BookingScreen(selectedCourtId: courtId),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              child: Image.network(
                court['image_url'] ?? 'https://picsum.photos/400/200',
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  court['name'] ?? '',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),

                Row(
                  children: [
                    Icon(
                      isAvailable ? Icons.check_circle : Icons.cancel,
                      color: isAvailable ? Colors.green : Colors.red,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isAvailable
                          ? '${availableSlots.length} khung giờ trống hôm nay'
                          : 'Hết slot hôm nay',
                      style: TextStyle(
                        color: isAvailable ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                GestureDetector(
                  onTap: isAvailable
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  BookingScreen(selectedCourtId: courtId),
                            ),
                          );
                        }
                      : null,
                  child: Container(
                    width: double.infinity,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF26A69A), Color(0xFF2BBBAD)],
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        'Đặt sân ngay',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                Text(
                  court['location'] ?? '',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 6),
                Text(
                  '${court['price_per_hour']} VND / giờ',
                  style: const TextStyle(
                    color: Colors.teal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

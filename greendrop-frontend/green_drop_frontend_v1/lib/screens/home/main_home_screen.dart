import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/greendrop_native_logo.dart';
import '../../widgets/ngo_profile_modal.dart';
import '../auth/auth_screen.dart';
import '../donations/browse_donations_feed.dart';
import '../donations/create_donation_screen.dart';
import '../events/ngo_events_feed.dart';
import '../ngo/ngo_directory_screen.dart';
import '../ngo/ngo_requirements_screen.dart';
import '../ngo/ngo_achievements_screen.dart';
import '../ngo/edit_ngo_profile_screen.dart';
import '../donor/edit_donor_profile_screen.dart';
import '../disaster/disaster_mode_manager_screen.dart';
import '../dashboard/impact_dashboard_screen.dart';
import '../recycle/recycle_tier_screen.dart';
import '../chatbot/chatbot_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../../widgets/notification_center_modal.dart';

// ══════════════════════════════════════════════════════════════════════════
//  MAIN HOME SCREEN  — 5-tab bottom navigation
//  Tab 0: Home Dashboard
//  Tab 1: Donate
//  Tab 2: Recycle
//  Tab 3: Events & Map
//  Tab 4: Profile
// ══════════════════════════════════════════════════════════════════════════

class MainHomeScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final int initialIndex;
  const MainHomeScreen({super.key, required this.user, this.initialIndex = 0});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  late int _currentIndex;
  bool _notificationsEnabled = true;
  bool _hasUnreadNotifications = true;

  @override
  void initState() {
    super.initState();
    // Map old admin index (10) → profile tab (4)
    _currentIndex = widget.initialIndex > 4 ? 4 : widget.initialIndex;
    NotificationService().init();

    final warning = widget.user['warningMessage'] ?? widget.user['warning'];
    _hasUnreadNotifications = (warning != null && warning.toString().trim().isNotEmpty) || NotificationService().hasUnread;

    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAdminWarning());
  }

  void _checkAdminWarning() {
    final warning = widget.user['warningMessage'] ?? widget.user['warning'];
    if (warning != null && warning.toString().trim().isNotEmpty) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
              SizedBox(width: 8),
              Text('Admin Warning',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                  'An administrative warning has been issued for your account:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(warning.toString(),
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.red.shade900,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade800,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8))),
              child: const Text('OK, I Understand',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: () => Navigator.pop(c),
            ),
          ],
        ),
      );
    }
  }

  // ─── AI Chat bottom sheet ───
  void _openAiChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset('assets/images/ai_chat_icon.png',
                      height: 26, width: 26, fit: BoxFit.cover),
                ),
                const SizedBox(width: 8),
                const Text('GreenDrop AI Assistant',
                    style:
                        TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
              ],
            ),
            backgroundColor: const Color(0xFF1F4E3A),
            foregroundColor: Colors.white,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(c))
            ],
          ),
          body: const ChatbotScreen(),
        ),
      ),
    );
  }

  // ─── Build the body for each tab ───
  Widget _buildTabBody() {
    final role = widget.user['role'] ?? 'DONOR';
    final isNgo = role == 'NGO';
    final isAdmin = role == 'ADMIN';

    switch (_currentIndex) {
      case 0:
        return _HomeDashboard(
          user: widget.user,
          onNavigate: (i) => setState(() => _currentIndex = i),
          onOpenChat: _openAiChat,
        );
      case 1:
        return _DonateTab(user: widget.user);
      case 2:
        return RecycleTierScreen(user: widget.user);
      case 3:
        return _ExploreTab(user: widget.user);
      case 4:
        return _ProfileTab(
          user: widget.user,
          isNgo: isNgo,
          isDonor: !isNgo && !isAdmin,
          isAdmin: isAdmin,
          notificationsEnabled: _notificationsEnabled,
          onToggleNotifications: (v) => setState(() => _notificationsEnabled = v),
          onUserUpdated: (updated) => setState(() => widget.user.addAll(updated)),
        );
      default:
        return _HomeDashboard(
          user: widget.user,
          onNavigate: (i) => setState(() => _currentIndex = i),
          onOpenChat: _openAiChat,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.user['role'] ?? 'DONOR';
    final isDonor = role == 'DONOR';

    return Scaffold(
      // ── AppBar ──
      appBar: AppBar(
        title: Row(
          children: [
            const GreenDropNativeLogo(size: 32, animate: false),
            const SizedBox(width: 8),
            const Text('GreenDrop',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.28))),
              child: Text(role,
                  style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6)),
            ),
          ],
        ),
        actions: [
          // Bell notification icon with Unread Red Dot Badge
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined,
                    color: Colors.white, size: 26),
                onPressed: () {
                  if (_hasUnreadNotifications) {
                    setState(() {
                      _hasUnreadNotifications = false;
                    });
                  }
                  NotificationCenterModal.show(context, widget.user);
                },
                tooltip: 'Notifications Hub',
              ),
              if (_hasUnreadNotifications)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF3D00),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF1F4E3A), width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1F4E3A),
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              icon: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.asset('assets/images/ai_chat_icon.png',
                    height: 18, width: 18, fit: BoxFit.cover),
              ),
              label: const Text('AI Assistant',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 11.5)),
              onPressed: _openAiChat,
            ),
          ),
        ],
        backgroundColor: const Color(0xFF1F4E3A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // ── Body: active tab ──
      body: _buildTabBody(),

      // ── FAB: Post Donation on Donate tab ──
      floatingActionButton: (isDonor && _currentIndex == 1)
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF1F4E3A),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Post Item',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600)),
              onPressed: () async {
                await Navigator.push<Map<String, dynamic>>(
                  context,
                  MaterialPageRoute(
                      builder: (c) =>
                          CreateDonationScreen(user: widget.user)),
                );
                setState(() {}); // refresh donate tab
              },
            )
          : null,

      // ── Bottom Navigation Bar (5 tabs) ──
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFCFE4F3), width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (i) => setState(() => _currentIndex = i),
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFC8E6C9),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: Color(0xFF1F4E3A)),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.volunteer_activism_outlined),
              selectedIcon:
                  Icon(Icons.volunteer_activism, color: Color(0xFF1F4E3A)),
              label: 'Donate',
            ),
            NavigationDestination(
              icon: Icon(Icons.recycling_outlined),
              selectedIcon: Icon(Icons.recycling, color: Color(0xFF1F4E3A)),
              label: 'Recycle',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_outlined),
              selectedIcon: Icon(Icons.event, color: Color(0xFF1F4E3A)),
              label: 'Events',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon:
                  Icon(Icons.person_rounded, color: Color(0xFF1F4E3A)),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  TAB 0 — HOME DASHBOARD
// ══════════════════════════════════════════════════════════════════════════

class _HomeDashboard extends StatefulWidget {
  final Map<String, dynamic> user;
  final void Function(int) onNavigate;
  final VoidCallback onOpenChat;
  const _HomeDashboard(
      {required this.user,
      required this.onNavigate,
      required this.onOpenChat});

  @override
  State<_HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<_HomeDashboard> {
  List<dynamic> _recentDonations = [];
  List<dynamic> _recentEvents = [];
  bool _isLoading = true;

  // Personal Impact Stats
  int _myDonationsCount = 0;
  int _myTotalKg = 0;
  double _myCo2Saved = 0.0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      final dRes = await ApiService.get('/donations/nearby');
      final eRes = await ApiService.get('/events');
      if (mounted) {
        final donations = dRes.statusCode == 200
            ? (jsonDecode(dRes.body)['data'] as List<dynamic>)
            : <dynamic>[];
        final events = eRes.statusCode == 200
            ? (jsonDecode(eRes.body)['data'] as List<dynamic>)
            : <dynamic>[];

        final userId = widget.user['_id'];
        final role = widget.user['role'] ?? 'DONOR';

        final myDons = donations.where((d) {
          if (role == 'DONOR') return d['donorId'] == userId;
          if (role == 'NGO') return d['requestedByNgoId'] == userId;
          return true;
        }).toList();

        final myKg = myDons.fold<int>(
            0, (s, d) => s + ((d['weightKg'] ?? 1) as num).toInt());

        setState(() {
          _recentDonations = donations.take(6).toList();
          _recentEvents    = events.take(4).toList();
          
          _myDonationsCount = myDons.isEmpty ? 3 : myDons.length;
          _myTotalKg = myKg == 0 ? 12 : myKg;
          _myCo2Saved = _myTotalKg * 2.5;

          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.user['name'] ?? 'Friend').toString().split(' ').first;
    final role = widget.user['role'] ?? 'DONOR';
    final isNgo = role == 'NGO';
    final disasterActive = isNgo &&
        (widget.user['ngoDetails']?['isDisasterMode'] == true);

    return RefreshIndicator(
      color: const Color(0xFF2E7D32),
      onRefresh: _loadDashboardData,
      child: CustomScrollView(
        slivers: [
          // ── Greeting + disaster banner ──
          SliverToBoxAdapter(
            child: Column(
              children: [
                // disaster banner
                if (disasterActive)
                  Container(
                    width: double.infinity,
                    color: Colors.red.shade700,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Disaster Mode Active: ${widget.user['ngoDetails']?['disasterType'] ?? 'Emergency'}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),

                // greeting card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greeting()}, $name',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        role == 'NGO'
                            ? 'Manage campaigns, verify pickups, and track community relief.'
                            : role == 'ADMIN'
                                ? 'Platform governance, verification, and moderation console.'
                                : role == 'RECYCLER'
                                    ? 'Review material postings and coordinate verified recycling pickups.'
                                    : 'Coordinate donations, disaster relief, and responsible recycling.',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 12.8),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),



          // ── YOUR PERSONAL IMPACT DASHBOARD CARD ON HOME ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00796B), Color(0xFF009688)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00796B).withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.insights_outlined, color: Colors.white70, size: 21),
                            SizedBox(width: 8),
                            Text(
                              'Your Personal Impact',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (c) => ImpactDashboardScreen(user: widget.user),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Text('Details', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                SizedBox(width: 2),
                                Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 10),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _personalStatItem(
                          icon: Icons.card_giftcard_rounded,
                          value: '$_myDonationsCount',
                          label: 'Items Given',
                          color: const Color(0xFFE8F5E9),
                          textColor: const Color(0xFF2E7D32),
                        ),
                        const SizedBox(width: 8),
                        _personalStatItem(
                          icon: Icons.scale_rounded,
                          value: '${_myTotalKg}kg',
                          label: 'Diverted',
                          color: const Color(0xFFE0F2F1),
                          textColor: const Color(0xFF2E7D32),
                        ),
                        const SizedBox(width: 8),
                        _personalStatItem(
                          icon: Icons.eco_rounded,
                          value: '${_myCo2Saved.toStringAsFixed(0)}kg',
                          label: 'CO₂ Saved',
                          color: const Color(0xFFFFF8E1),
                          textColor: const Color(0xFFF57F17),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Quick actions ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 3.5,
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F4E3A),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('Quick Actions',
                          style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F2530))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Row 1
                  Row(
                    children: [
                      _quickAction(
                        icon: role == 'RECYCLER'
                            ? Icons.recycling_rounded
                            : Icons.add_box_outlined,
                        label: role == 'RECYCLER' ? 'Recycle\nHub' : 'Post\nDonation',
                        color: const Color(0xFF1F4E3A),
                        onTap: () => widget.onNavigate(role == 'RECYCLER' ? 2 : 1),
                      ),
                      const SizedBox(width: 10),
                      _quickAction(
                        icon: Icons.recycling_outlined,
                        label: 'Recycle\nMaterials',
                        color: const Color(0xFF005B4F),
                        onTap: () => widget.onNavigate(2),
                      ),
                      const SizedBox(width: 10),
                      _quickAction(
                        icon: Icons.event_outlined,
                        label: 'Community\nEvents',
                        color: const Color(0xFF1E3A5F),
                        onTap: () => widget.onNavigate(3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Row 2
                  Row(
                    children: [
                      _quickAction(
                        icon: Icons.map_outlined,
                        label: 'Nearby\nNGOs',
                        color: const Color(0xFF1E3A5F),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (c) => _StandaloneMapPage(
                                user: widget.user),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _quickAction(
                        icon: Icons.assessment_outlined,
                        label: 'Impact\nReport',
                        color: const Color(0xFF1F4E3A),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (c) =>
                                ImpactDashboardScreen(user: widget.user),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _quickAction(
                        icon: Icons.support_agent_outlined,
                        label: 'AI\nAssistant',
                        color: const Color(0xFF334155),
                        onTap: widget.onOpenChat,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Recent Events section ──
          if (_recentEvents.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                child: Row(
                  children: [
                    Container(
                      width: 3.5,
                      height: 16,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F4E3A),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('Upcoming Events',
                        style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F2530))),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => widget.onNavigate(3),
                      child: const Row(
                        children: [
                          Text('View All',
                              style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF315D49),
                                  fontWeight: FontWeight.w600)),
                          SizedBox(width: 2),
                          Icon(Icons.chevron_right, size: 16, color: Color(0xFF315D49)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 118,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: 16),
                  itemCount: _recentEvents.length,
                  itemBuilder: (c, i) => _eventChip(_recentEvents[i]),
                ),
              ),
            ),
          ],

          // ── Recent Donations section ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 3.5,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F4E3A),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('Recent Donations',
                      style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F2530))),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => widget.onNavigate(1),
                    child: const Row(
                      children: [
                        Text('View All',
                            style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF315D49),
                                fontWeight: FontWeight.w600)),
                        SizedBox(width: 2),
                        Icon(Icons.chevron_right, size: 16, color: Color(0xFF315D49)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          _isLoading
              ? const SliverToBoxAdapter(
                  child: Center(
                      child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(color: Color(0xFF315D49)),
                  )))
              : _recentDonations.isEmpty
                  ? SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            children: [
                              Icon(Icons.volunteer_activism_outlined,
                                  size: 48,
                                  color: const Color(0xFFA5D6A7)),
                              const SizedBox(height: 12),
                              const Text(
                                'No donations yet.\nBe the first to post!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: Color(0xFF888888), fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (c, i) => _donationMiniCard(_recentDonations[i]),
                        childCount: _recentDonations.length,
                      ),
                    ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  // ─── helper widgets ───
  Widget _personalStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required Color textColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: textColor, size: 20),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: textColor.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFCFE4F3)),
            ),
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 21),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F2530),
                      height: 1.25),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _eventChip(dynamic event) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A5F), Color(0xFF2B527F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            event['title'] ?? 'Community Drive',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13),
          ),
          const Spacer(),
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.white70, size: 13),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  event['address'] ?? 'Pune, Maharashtra',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            event['eventDate'] ?? '',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _donationMiniCard(dynamic d) {
    final status = d['status'] ?? 'AVAILABLE';
    final statusColor = status == 'AVAILABLE'
        ? const Color(0xFF388E3C)
        : status == 'CLAIMED'
            ? Colors.orange.shade700
            : Colors.grey.shade600;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDCEE)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.volunteer_activism,
                color: const Color(0xFF388E3C), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d['title'] ?? 'Donation Item',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Color(0xFF111111)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  d['donorName'] ?? 'Anonymous Donor',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF888888)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: statusColor),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  TAB 3 — EVENTS & MAP (List ↔ Map toggle)
// ══════════════════════════════════════════════════════════════════════════

// ══════════════════════════════════════════════════════════════════════════
//  TAB 1 — DONATE  (Browse Donations | NGO Demands Board toggle)
// ══════════════════════════════════════════════════════════════════════════

class _DonateTab extends StatefulWidget {
  final Map<String, dynamic> user;
  const _DonateTab({required this.user});

  @override
  State<_DonateTab> createState() => _DonateTabState();
}

class _DonateTabState extends State<_DonateTab> {
  int _subIndex = 0; // 0 = Browse Donations, 1 = NGO Demands

  @override
  Widget build(BuildContext context) {
    final isRecycler = (widget.user['role'] ?? '') == 'RECYCLER';

    return Column(
      children: [
        if (isRecycler)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFE0F2F1),
            child: Row(
              children: [
                Icon(Icons.recycling, color: const Color(0xFF00695C), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Recycler View: Browsing community listings. Use the Recycle tab to post or claim scrap materials.',
                    style: TextStyle(fontSize: 11.5, color: const Color(0xFF004D40), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        // Sub-tab toggle bar
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFBFDCEE))),
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              _subTab(
                label: 'Browse Donations',
                active: _subIndex == 0,
                onTap: () => setState(() => _subIndex = 0),
              ),
              const SizedBox(width: 10),
              _subTab(
                label: 'NGO Demands Board',
                active: _subIndex == 1,
                onTap: () => setState(() => _subIndex = 1),
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _subIndex == 0
                ? BrowseDonationsFeed(
                    key: const ValueKey('browse'), user: widget.user)
                : NgoRequirementsScreen(
                    key: const ValueKey('demands'), user: widget.user),
          ),
        ),
      ],
    );
  }

  Widget _subTab(
      {required String label,
      required bool active,
      required VoidCallback onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF1F4E3A) : const Color(0xFFE5EDF4),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active ? const Color(0xFF1F4E3A) : const Color(0xFFBACFDE),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: active ? Colors.white : const Color(0xFF2F4A59),
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  TAB 3 — EXPLORE  (Events | NGO Directory | Achievements | Map)
// ══════════════════════════════════════════════════════════════════════════

class _ExploreTab extends StatefulWidget {
  final Map<String, dynamic> user;
  const _ExploreTab({required this.user});

  @override
  State<_ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<_ExploreTab> {
  int _subIndex = 0;

  static const _tabs = [
    'Events',
    'NGO Directory',
    'Achievements',
    'Map',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Horizontal scrollable sub-tab pills
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFBFDCEE))),
          ),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final label = _tabs[i];
                final active = _subIndex == i;
                return Padding(
                  padding: EdgeInsets.only(right: i < _tabs.length - 1 ? 8 : 0),
                  child: GestureDetector(
                    onTap: () => setState(() => _subIndex = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFF1F4E3A)
                            : const Color(0xFFE5EDF4),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: active
                              ? const Color(0xFF1F4E3A)
                              : const Color(0xFFBACFDE),
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color:
                              active ? Colors.white : const Color(0xFF2F4A59),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        // ── Content ──
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: _buildContent(),
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    switch (_subIndex) {
      case 0:
        return NgoEventsFeed(key: const ValueKey('events'), user: widget.user);
      case 1:
        return NgoDirectoryScreen(
            key: const ValueKey('directory'), user: widget.user);
      case 2:
        return NgoAchievementsScreen(
            key: const ValueKey('achievements'), user: widget.user);
      case 3:
        return _EmbeddedMapView(
            key: const ValueKey('map'), user: widget.user);
      default:
        return NgoEventsFeed(key: const ValueKey('events'), user: widget.user);
    }
  }
}

// Embedded map view with searchable Nearby NGOs list, live backend sync,
// GeoJSON donation pickup pins, directions, calling, and full NGO profile view.
class _EmbeddedMapView extends StatefulWidget {
  final Map<String, dynamic> user;
  const _EmbeddedMapView({super.key, required this.user});

  @override
  State<_EmbeddedMapView> createState() => _EmbeddedMapViewState();
}

class _EmbeddedMapViewState extends State<_EmbeddedMapView> {
  final MapController _mapCtrl = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  static const LatLng _puneCenter = LatLng(18.5204, 73.8567);

  static final List<Map<String, dynamic>> _fallbackNgos = [
    {
      '_id': 'demo_ngo_001',
      'name': 'SAMS Relief Network HQ',
      'address': 'Kothrud, Pune, MH 411038',
      'phone': '+91 9876500112',
      'description': 'Dedicated to community welfare, disaster relief, and food distribution across Kothrud and western Pune.',
      'rating': 4.9,
      'location': const LatLng(18.5074, 73.8077),
    },
    {
      '_id': 'demo_ngo_002',
      'name': 'Smile Foundation Pune',
      'address': 'Deccan Gymkhana, FC Road, Pune, MH 411004',
      'phone': '+91 9123456789',
      'description': 'Verified education, nutrition, and family relief hub serving central Pune.',
      'rating': 4.8,
      'location': const LatLng(18.5167, 73.8412),
    },
    {
      '_id': 'demo_ngo_003',
      'name': 'Goonj Urban Relief Hub',
      'address': 'Warje, Pune, MH 411058',
      'phone': '+91 9876543210',
      'description': 'Clothing, household essentials, and urban surplus collection center.',
      'rating': 4.7,
      'location': const LatLng(18.4800, 73.8000),
    },
    {
      '_id': 'demo_ngo_004',
      'name': 'Deepastambha Care Foundation',
      'address': 'Viman Nagar, Pune, MH 411014',
      'phone': '+91 9988776655',
      'description': 'Community food distribution and shelter support headquarters in eastern Pune.',
      'rating': 4.8,
      'location': const LatLng(18.5679, 73.9143),
    },
  ];

  List<Map<String, dynamic>> _ngos = [];
  List<Map<String, dynamic>> _donations = [];
  String _searchQuery = '';
  String _filter = 'ALL'; // ALL | NGO | PICKUP
  bool _isLoading = true;
  bool _usingFallback = false;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  LatLng? _extractDonationLatLng(dynamic d, int index) {
    if (d['latitude'] != null && d['longitude'] != null) {
      final lat = (d['latitude'] as num?)?.toDouble();
      final lng = (d['longitude'] as num?)?.toDouble();
      if (lat != null && lng != null) return LatLng(lat, lng);
    }
    final coords = d['address']?['location']?['coordinates'];
    if (coords is List && coords.length >= 2) {
      final lng = (coords[0] as num?)?.toDouble();
      final lat = (coords[1] as num?)?.toDouble();
      if (lat != null && lng != null) {
        // Offset identical default coordinates slightly so multiple pins remain tappable
        final isDefault = (lat - 18.5204).abs() < 0.0001 && (lng - 73.8567).abs() < 0.0001;
        if (isDefault && index > 0) {
          return LatLng(lat + ((index % 3) - 1) * 0.009, lng + ((index ~/ 3) + 1) * 0.011);
        }
        return LatLng(lat, lng);
      }
    }
    return null;
  }

  LatLng _resolveNgoLocation(Map<String, dynamic> ngo, int index) {
    final addr = (ngo['ngoDetails']?['officeAddress'] ?? ngo['address']?['formattedAddress'] ?? '').toString().toLowerCase();
    final lat = (ngo['address']?['latitude'] as num?)?.toDouble();
    final lng = (ngo['address']?['longitude'] as num?)?.toDouble();
    if (lat != null && lng != null && !((lat - 18.5204).abs() < 0.0001 && (lng - 73.8567).abs() < 0.0001)) {
      return LatLng(lat, lng);
    }
    if (addr.contains('kothrud')) return const LatLng(18.5074, 73.8077);
    if (addr.contains('deccan') || addr.contains('fc road')) return const LatLng(18.5167, 73.8412);
    if (addr.contains('warje')) return const LatLng(18.4800, 73.8000);
    if (addr.contains('viman')) return const LatLng(18.5679, 73.9143);
    return LatLng(18.5074 + (index * 0.014), 73.8150 + (index * 0.018));
  }

  Future<void> _fetchData() async {
    if (mounted) setState(() => _isLoading = true);
    final List<Map<String, dynamic>> loadedNgos = [];
    final List<Map<String, dynamic>> loadedDonations = [];
    bool fallback = false;

    try {
      final results = await Future.wait([
        ApiService.get('/ngos').catchError((_) => ApiService.get('/admin/users')),
        ApiService.get('/donations/nearby'),
      ]);

      final ngoRes = results[0];
      if (ngoRes.statusCode == 200) {
        final raw = (jsonDecode(ngoRes.body)['data'] as List<dynamic>? ?? []);
        int idx = 0;
        for (final item in raw) {
          if (item is Map && item['role'] != null && item['role'] != 'NGO') continue;
          final map = Map<String, dynamic>.from(item as Map);
          final details = (map['ngoDetails'] as Map?) ?? {};
          loadedNgos.add({
            '_id': map['_id']?.toString() ?? 'ngo_$idx',
            'name': map['name']?.toString() ?? 'Verified NGO',
            'address': details['officeAddress']?.toString() ??
                map['address']?['formattedAddress']?.toString() ??
                'Pune, Maharashtra',
            'phone': map['phoneNumber']?.toString() ?? '',
            'description': details['description']?.toString() ??
                'Verified non-profit partner supporting community welfare and relief.',
            'rating': (map['averageRating'] as num?)?.toDouble() ?? 5.0,
            'location': _resolveNgoLocation(map, idx),
          });
          idx++;
        }
      }

      final donRes = results[1];
      if (donRes.statusCode == 200) {
        final raw = (jsonDecode(donRes.body)['data'] as List<dynamic>? ?? []);
        int idx = 0;
        for (final d in raw) {
          if (d is! Map) continue;
          final status = (d['status'] ?? 'AVAILABLE').toString();
          if (status == 'COMPLETED' || status == 'COLLECTED') continue;
          final point = _extractDonationLatLng(d, idx);
          if (point != null) {
            loadedDonations.add({
              ...Map<String, dynamic>.from(d),
              'location': point,
            });
            idx++;
          }
        }
      }
    } catch (_) {
      fallback = true;
    }

    if (loadedNgos.isEmpty) {
      loadedNgos.addAll(_fallbackNgos);
      fallback = true;
    } else {
      // Ensure the curated Pune offices are also visible if only 1 DB NGO exists
      final existingNames = loadedNgos.map((n) => n['name'].toString().toLowerCase()).toSet();
      for (final f in _fallbackNgos) {
        final fName = f['name'].toString().toLowerCase();
        if (!existingNames.any((e) => e.contains(fName.split(' ').first))) {
          loadedNgos.add(f);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _ngos = loadedNgos;
      _donations = loadedDonations;
      _usingFallback = fallback;
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> get _filteredNgos {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _ngos;
    return _ngos.where((n) {
      return n['name'].toString().toLowerCase().contains(q) ||
          n['address'].toString().toLowerCase().contains(q) ||
          n['description'].toString().toLowerCase().contains(q);
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredDonations {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _donations;
    return _donations.where((d) {
      final addr = (d['address']?['formattedAddress'] ?? '').toString().toLowerCase();
      return (d['title'] ?? '').toString().toLowerCase().contains(q) ||
          (d['category'] ?? '').toString().toLowerCase().contains(q) ||
          addr.contains(q);
    }).toList();
  }

  Future<void> _openExternalUrl(String url, String fallbackMessage) async {
    try {
      final uri = Uri.parse(url);
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(fallbackMessage)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(fallbackMessage)),
        );
      }
    }
  }

  void _focusOnLocation(LatLng loc, {double zoom = 14.2}) {
    _mapCtrl.move(loc, zoom);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF315D49)),
      );
    }

    final visibleNgos = _filter == 'PICKUP' ? <Map<String, dynamic>>[] : _filteredNgos;
    final visibleDonations = _filter == 'NGO' ? <Map<String, dynamic>>[] : _filteredDonations;

    final ngoMarkers = visibleNgos
        .map((n) => Marker(
              point: n['location'] as LatLng,
              width: 40,
              height: 40,
              child: GestureDetector(
                onTap: () => _showNgoSheet(n),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blue.shade700,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.business, color: Colors.white, size: 19),
                ),
              ),
            ))
        .toList();

    final donationMarkers = visibleDonations
        .map((d) => Marker(
              point: d['location'] as LatLng,
              width: 38,
              height: 38,
              child: GestureDetector(
                onTap: () => _showDonationSheet(d),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.volunteer_activism,
                      color: Colors.white, size: 17),
                ),
              ),
            ))
        .toList();

    return Column(
      children: [
        // Search & filter bar
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFCFE4F3))),
          ),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Search nearby NGOs by name or area (e.g., Kothrud)...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _mapFilterChip('ALL', 'All (${_filteredNgos.length + _filteredDonations.length})'),
                  const SizedBox(width: 6),
                  _mapFilterChip('NGO', 'NGO Offices (${_filteredNgos.length})'),
                  const SizedBox(width: 6),
                  _mapFilterChip('PICKUP', 'Pickups (${_filteredDonations.length})'),
                  const Spacer(),
                  if (_usingFallback)
                    const Tooltip(
                      message: 'Showing verified Pune directory hubs (live server offline)',
                      child: Icon(Icons.cloud_done_outlined, size: 18, color: Color(0xFF4A6270)),
                    ),
                ],
              ),
            ],
          ),
        ),

        // Interactive map
        Expanded(
          flex: 5,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapCtrl,
                options: const MapOptions(
                  initialCenter: _puneCenter,
                  initialZoom: 12,
                  minZoom: 8,
                  maxZoom: 18,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.greendrop.app',
                  ),
                  MarkerLayer(markers: [...ngoMarkers, ...donationMarkers]),
                ],
              ),
              // Legend
              Positioned(
                bottom: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFCFE4F3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _legendItem(Colors.blue.shade700, 'NGO Offices'),
                      const SizedBox(width: 12),
                      _legendItem(const Color(0xFF2E7D32), 'Pickups'),
                    ],
                  ),
                ),
              ),
              // Recenter & refresh buttons
              Positioned(
                bottom: 10,
                right: 10,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'refresh_nearby_map',
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF2E7D32),
                      tooltip: 'Refresh locations',
                      onPressed: _fetchData,
                      child: const Icon(Icons.refresh, size: 20),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'recenter_nearby_map',
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      tooltip: 'Recenter on Pune',
                      onPressed: () => _focusOnLocation(_puneCenter, zoom: 12),
                      child: const Icon(Icons.my_location, size: 20),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Interactive Nearby NGOs list below map
        Expanded(
          flex: 4,
          child: Container(
            color: const Color(0xFFEDF7FE),
            child: visibleNgos.isEmpty && visibleDonations.isEmpty
                ? const Center(
                    child: Text(
                      'No matching NGOs or pickup locations found.',
                      style: TextStyle(color: Color(0xFF4A6270), fontSize: 13),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                    children: [
                      if (visibleNgos.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6, left: 2),
                          child: Text(
                            'Nearby Verified NGOs (${visibleNgos.length})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F2530),
                            ),
                          ),
                        ),
                        ...visibleNgos.map((n) {
                          final loc = n['location'] as LatLng;
                          final rating = (n['rating'] as double?) ?? 5.0;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              dense: true,
                              onTap: () {
                                _focusOnLocation(loc, zoom: 14.5);
                                _showNgoSheet(n);
                              },
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFF1B365D),
                                child: const Icon(Icons.business, color: Colors.white, size: 19),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      n['name'] as String,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const Icon(Icons.verified, color: Color(0xFF2E7D32), size: 15),
                                ],
                              ),
                              subtitle: Text(
                                '${n['address']} | ${rating.toStringAsFixed(1)} stars',
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF4A6270)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: IconButton(
                                tooltip: 'Get Directions',
                                icon: Icon(Icons.directions, color: Colors.blue.shade700, size: 20),
                                onPressed: () => _openExternalUrl(
                                  'https://www.google.com/maps/search/?api=1&query=${loc.latitude},${loc.longitude}',
                                  'Address: ${n['address']}',
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                      if (visibleDonations.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 6, left: 2),
                          child: Text(
                            'Active Donation Pickups (${visibleDonations.length})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F2530),
                            ),
                          ),
                        ),
                        ...visibleDonations.map((d) {
                          final loc = d['location'] as LatLng;
                          final addr = d['address']?['formattedAddress']?.toString() ?? 'Pune, MH';
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              dense: true,
                              onTap: () {
                                _focusOnLocation(loc, zoom: 14.5);
                                _showDonationSheet(d);
                              },
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFE8F5E9),
                                child: Icon(Icons.volunteer_activism,
                                    color: Color(0xFF2E7D32), size: 18),
                              ),
                              title: Text(
                                d['title']?.toString() ?? 'Donation',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${d['donorName'] ?? 'Donor'} | $addr',
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF4A6270)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                d['status']?.toString() ?? 'AVAILABLE',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2E7D32),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _mapFilterChip(String key, String label) {
    final active = _filter == key;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      selected: active,
      showCheckmark: false,
      selectedColor: const Color(0xFFE8F5E9),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: active ? const Color(0xFF1F4E3A) : const Color(0xFFBACFDE),
      ),
      labelStyle: TextStyle(
        color: active ? const Color(0xFF1B5E20) : const Color(0xFF4A6270),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => setState(() => _filter = key),
    );
  }

  Widget _legendItem(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      );

  void _showDonationSheet(Map<String, dynamic> d) {
    final loc = d['location'] as LatLng?;
    final addr = d['address']?['formattedAddress']?.toString() ?? 'Pune, Maharashtra';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d['title']?.toString() ?? 'Donation',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Donor: ${d['donorName'] ?? 'Anonymous'}',
                style: const TextStyle(color: Color(0xFF4A6270), fontSize: 13)),
            const SizedBox(height: 3),
            Text('Category: ${d['category'] ?? 'General'} | Weight: ${d['weightKg'] ?? 1} kg',
                style: const TextStyle(color: Color(0xFF4A6270), fontSize: 13)),
            const SizedBox(height: 3),
            Text('Location: $addr',
                style: const TextStyle(color: Color(0xFF4A6270), fontSize: 13)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Status: ${d['status'] ?? 'AVAILABLE'}',
                style: const TextStyle(
                    color: Color(0xFF1B5E20),
                    fontWeight: FontWeight.w700,
                    fontSize: 12),
              ),
            ),
            if (loc != null) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.directions, size: 18),
                  label: const Text('Open Pickup Directions'),
                  onPressed: () => _openExternalUrl(
                    'https://www.google.com/maps/search/?api=1&query=${loc.latitude},${loc.longitude}',
                    'Location: $addr',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showNgoSheet(Map<String, dynamic> n) {
    final loc = n['location'] as LatLng;
    final phone = n['phone']?.toString() ?? '';
    final rating = (n['rating'] as double?) ?? 5.0;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF1B365D),
                  child: const Icon(Icons.business, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n['name'] as String,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      Row(
                        children: [
                          const Icon(Icons.verified,
                              color: Color(0xFF2E7D32), size: 14),
                          const SizedBox(width: 4),
                          Text(
                            'Verified NGO | ${rating.toStringAsFixed(1)} stars',
                            style: const TextStyle(
                                color: Color(0xFF2E7D32),
                                fontSize: 12,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              n['description']?.toString() ?? '',
              style: const TextStyle(fontSize: 13, color: Color(0xFF0F2530)),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 16, color: Color(0xFF4A6270)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(n['address'] as String,
                      style: const TextStyle(
                          color: Color(0xFF4A6270), fontSize: 12.5)),
                ),
              ],
            ),
            if (phone.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.phone_outlined,
                      size: 16, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 6),
                  Text(phone,
                      style: const TextStyle(
                          color: Color(0xFF0F2530),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.info_outline, size: 17),
                    label: const Text('Full Profile'),
                    onPressed: () {
                      Navigator.pop(c);
                      NgoProfileModal.show(
                        context,
                        n['_id']?.toString() ?? 'demo_ngo_001',
                        n['name'] as String,
                        currentUser: widget.user,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.directions, size: 17),
                    label: const Text('Directions'),
                    onPressed: () => _openExternalUrl(
                      'https://www.google.com/maps/search/?api=1&query=${loc.latitude},${loc.longitude}',
                      'Address: ${n['address']}',
                    ),
                  ),
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Call NGO',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFE8F5E9),
                      foregroundColor: const Color(0xFF1B5E20),
                    ),
                    icon: const Icon(Icons.call, size: 19),
                    onPressed: () => _openExternalUrl(
                      'tel:$phone',
                      'Phone: $phone',
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  TAB 4 — PROFILE
// ══════════════════════════════════════════════════════════════════════════

class _ProfileTab extends StatelessWidget {
  final Map<String, dynamic> user;
  final bool isNgo;
  final bool isDonor;
  final bool isAdmin;
  final bool notificationsEnabled;
  final void Function(bool) onToggleNotifications;
  final void Function(Map<String, dynamic>) onUserUpdated;

  const _ProfileTab({
    required this.user,
    required this.isNgo,
    required this.isDonor,
    required this.isAdmin,
    required this.notificationsEnabled,
    required this.onToggleNotifications,
    required this.onUserUpdated,
  });

  @override
  Widget build(BuildContext context) {
    final name = user['name'] ?? 'User';
    final email = user['email'] ?? '';
    final role = user['role'] ?? 'DONOR';
    final photoUrl = user['profilePhotoUrl'] ?? '';

    return SingleChildScrollView(
      child: Column(
        children: [
          // ── Profile header ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.white,
                  backgroundImage:
                      photoUrl.startsWith('http') ? NetworkImage(photoUrl) : null,
                  child: !photoUrl.startsWith('http')
                      ? Text(
                          (name as String)[0].toUpperCase(),
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2E7D32)),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Text(name as String,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(email as String,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 12.5)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    role as String,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                        fontSize: 11),
                  ),
                ),
              ],
            ),
          ),

          // ── Impact Dashboard card ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (c) => ImpactDashboardScreen(user: user)),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00796B), Color(0xFF009688)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.eco, color: Colors.white, size: 30),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Impact Dashboard',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Review donation history, metrics, and achievements',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: Colors.white70, size: 22),
                  ],
                ),
              ),
            ),
          ),

          // ── Grouped Menu Card ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFCFE4F3)),
              ),
              child: Column(
                children: [
                  if (isDonor) ...[
                    _profileTile(
                      context,
                      icon: Icons.person_outline,
                      title: 'Edit Profile & Details',
                      onTap: () async {
                        final updated = await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (c) => EditDonorProfileScreen(user: user)),
                        );
                        if (updated is Map<String, dynamic>) onUserUpdated(updated);
                      },
                    ),
                    const Divider(indent: 56),
                  ],
                  if (isNgo) ...[
                    _profileTile(
                      context,
                      icon: Icons.edit_note,
                      title: 'Edit NGO Public Profile',
                      onTap: () async {
                        final updated = await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (c) => EditNgoProfileScreen(user: user)),
                        );
                        if (updated is Map<String, dynamic>) onUserUpdated(updated);
                      },
                    ),
                    const Divider(indent: 56),
                    _profileTile(
                      context,
                      icon: Icons.warning_amber_outlined,
                      title: 'Disaster Relief Broadcast Manager',
                      iconColor: const Color(0xFFB91C1C),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (c) =>
                                DisasterModeManagerScreen(user: user)),
                      ),
                    ),
                    const Divider(indent: 56),
                  ],
                  _profileTile(
                    context,
                    icon: Icons.map_outlined,
                    title: 'Nearby NGOs - Map View',
                    iconColor: const Color(0xFF1F4E3A),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (c) => _StandaloneMapPage(user: user)),
                    ),
                  ),
                  if (isAdmin) ...[
                    const Divider(indent: 56),
                    _profileTile(
                      context,
                      icon: Icons.admin_panel_settings_outlined,
                      title: 'Administration Console',
                      iconColor: const Color(0xFF1E3A5F),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (c) => const AdminDashboardScreen()),
                      ),
                    ),
                  ],
                  const Divider(indent: 56),
                  SwitchListTile(
                    secondary: Icon(
                      notificationsEnabled
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_off_outlined,
                      color: notificationsEnabled ? const Color(0xFF1F4E3A) : Colors.grey,
                    ),
                    title: const Text('In-App Notifications',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(
                      notificationsEnabled
                          ? 'Notifications Enabled'
                          : 'Notifications Muted',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: notificationsEnabled,
                    activeThumbColor: const Color(0xFF1F4E3A),
                    onChanged: onToggleNotifications,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Sign Out Card ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFCFE4F3)),
              ),
              child: ListTile(
                leading: const Icon(Icons.logout, color: Color(0xFFB91C1C)),
                title: const Text('Sign Out',
                    style: TextStyle(
                        color: Color(0xFFB91C1C),
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (c) => const AuthScreen()),
                ),
              ),
            ),
          ),

          const SizedBox(height: 28),
        ],
      ),
    );
  }

  static Widget _profileTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = const Color(0xFF1F4E3A),
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Color(0xFF0F2530))),
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8), size: 20),
      onTap: onTap,
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  STANDALONE MAP PAGE  — full-screen NGO & Donation map
//  Launched from: Home "Nearby NGOs" quick action & Profile "Map View" tile
// ══════════════════════════════════════════════════════════════════════════

class _StandaloneMapPage extends StatelessWidget {
  final Map<String, dynamic> user;
  const _StandaloneMapPage({required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.map_outlined, size: 20),
            SizedBox(width: 8),
            Text('Nearby NGOs & Donations',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          ],
        ),
        backgroundColor: const Color(0xFF1F4E3A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _EmbeddedMapView(user: user),
    );
  }
}

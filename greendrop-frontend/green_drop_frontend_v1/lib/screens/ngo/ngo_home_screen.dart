import 'dart:convert';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/greendrop_native_logo.dart';
import '../../widgets/notification_center_modal.dart';
import '../auth/auth_screen.dart';
import '../chatbot/chatbot_screen.dart';
import '../dashboard/impact_dashboard_screen.dart';
import '../disaster/disaster_mode_manager_screen.dart';
import '../donations/browse_donations_feed.dart';
import '../events/ngo_events_feed.dart';
import '../map/donations_map_screen.dart';
import 'edit_ngo_profile_screen.dart';
import 'ngo_achievements_screen.dart';
import 'ngo_directory_screen.dart';
import 'ngo_requirements_screen.dart';

// Dedicated NGO Operations Console (Executive Navy Slate theme)
class NgoHomeScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final int initialIndex;
  const NgoHomeScreen({super.key, required this.user, this.initialIndex = 0});

  @override
  State<NgoHomeScreen> createState() => _NgoHomeScreenState();
}

class _NgoHomeScreenState extends State<NgoHomeScreen> {
  static const Color _navy = Color(0xFF1F4E3A);
  static const Color _navyDeep = Color(0xFF173B2B);
  static const Color _border = Color(0xFFCFE4F3);

  late int _currentIndex;
  bool _notificationsEnabled = true;
  bool _hasUnreadNotifications = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4);
    NotificationService().init();
    _hasUnreadNotifications = NotificationService().hasUnread;
  }

  void _openAiChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (c) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset('assets/images/ai_chat_icon.png',
                      height: 24, width: 24, fit: BoxFit.cover),
                ),
                const SizedBox(width: 8),
                const Text('GreenDrop AI Assistant',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
              ],
            ),
            backgroundColor: _navy,
            foregroundColor: Colors.white,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(c),
              ),
            ],
          ),
          body: const ChatbotScreen(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _NgoConsoleDashboard(
          user: widget.user,
          onNavigate: (i) => setState(() => _currentIndex = i),
          onOpenChat: _openAiChat,
          onUserUpdated: (updated) => setState(() => widget.user.addAll(updated)),
        );
      case 1:
        return BrowseDonationsFeed(user: widget.user);
      case 2:
        return NgoRequirementsScreen(user: widget.user);
      case 3:
        return _NgoEventsAndMapTab(user: widget.user);
      case 4:
        return _NgoProfileTab(
          user: widget.user,
          notificationsEnabled: _notificationsEnabled,
          onToggleNotifications: (v) => setState(() => _notificationsEnabled = v),
          onUserUpdated: (updated) => setState(() => widget.user.addAll(updated)),
        );
      default:
        return _NgoConsoleDashboard(
          user: widget.user,
          onNavigate: (i) => setState(() => _currentIndex = i),
          onOpenChat: _openAiChat,
          onUserUpdated: (updated) => setState(() => widget.user.addAll(updated)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF7FE),
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            const GreenDropNativeLogo(size: 30, animate: false),
            const SizedBox(width: 8),
            const Text('GreenDrop',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17.5)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: const Text(
                'NGO CONSOLE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined,
                    color: Colors.white, size: 24),
                tooltip: 'Notifications',
                onPressed: () {
                  if (_hasUnreadNotifications) {
                    setState(() => _hasUnreadNotifications = false);
                  }
                  NotificationCenterModal.show(context, widget.user);
                },
              ),
              if (_hasUnreadNotifications)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(color: _navyDeep, width: 1.5),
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
                foregroundColor: _navy,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.asset('assets/images/ai_chat_icon.png',
                    height: 18, width: 18, fit: BoxFit.cover),
              ),
              label: const Text('AI Assistant',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5)),
              onPressed: _openAiChat,
            ),
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _border, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (i) => setState(() => _currentIndex = i),
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFC8E6C9),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard, color: _navy),
              label: 'Console',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2, color: _navy),
              label: 'Donations',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment, color: _navy),
              label: 'Demands',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_outlined),
              selectedIcon: Icon(Icons.event, color: _navy),
              label: 'Events',
            ),
            NavigationDestination(
              icon: Icon(Icons.corporate_fare_outlined),
              selectedIcon: Icon(Icons.corporate_fare, color: _navy),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _NgoConsoleDashboard extends StatefulWidget {
  final Map<String, dynamic> user;
  final void Function(int) onNavigate;
  final VoidCallback onOpenChat;
  final void Function(Map<String, dynamic>) onUserUpdated;

  const _NgoConsoleDashboard({
    required this.user,
    required this.onNavigate,
    required this.onOpenChat,
    required this.onUserUpdated,
  });

  @override
  State<_NgoConsoleDashboard> createState() => _NgoConsoleDashboardState();
}

class _NgoConsoleDashboardState extends State<_NgoConsoleDashboard> {
  static const Color _navy = Color(0xFF1F4E3A);

  List<dynamic> _donations = [];
  List<dynamic> _requirements = [];
  List<dynamic> _events = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.get('/donations/nearby'),
        ApiService.get('/ngo/requirements'),
        ApiService.get('/events'),
      ]);
      if (!mounted) return;
      setState(() {
        _donations = results[0].statusCode == 200
            ? (jsonDecode(results[0].body)['data'] as List<dynamic>? ?? [])
            : [];
        _requirements = results[1].statusCode == 200
            ? (jsonDecode(results[1].body)['data'] as List<dynamic>? ?? [])
            : [];
        _events = results[2].statusCode == 200
            ? (jsonDecode(results[2].body)['data'] as List<dynamic>? ?? [])
            : [];
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ngoName = widget.user['name']?.toString() ?? 'Verified NGO';
    final ngoDetails = (widget.user['ngoDetails'] as Map?) ?? {};
    final disasterActive = ngoDetails['isDisasterMode'] == true;
    final officeAddress = ngoDetails['officeAddress']?.toString() ?? 'Pune, Maharashtra';

    final availableCount = _donations.where((d) => d['status'] == 'AVAILABLE').length;
    final activeRequests = _donations
        .where((d) => d['status'] == 'REQUESTED' || d['status'] == 'ACCEPTED')
        .length;
    final completedCount = _donations
        .where((d) => d['status'] == 'COMPLETED' || d['status'] == 'COLLECTED')
        .length;

    return RefreshIndicator(
      color: _navy,
      onRefresh: _loadData,
      child: CustomScrollView(
        slivers: [
          if (disasterActive)
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                color: const Color(0xFFB91C1C),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Disaster Relief Mode Active: ${ngoDetails['disasterType'] ?? 'Emergency'}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Light elegant green NGO organization header
          SliverToBoxAdapter(
            child: Container(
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
                  const Row(
                    children: [
                      Icon(Icons.verified, color: Colors.white, size: 17),
                      SizedBox(width: 6),
                      Text(
                        'VERIFIED NGO ORGANIZATION',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ngoName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Headquarters: $officeAddress',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // NGO Operations KPI Card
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
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.analytics_outlined, color: Colors.white70, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Operations Summary',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _kpiBox(
                          label: 'Available',
                          value: '$availableCount',
                          bg: const Color(0xFFE8F5E9),
                          fg: const Color(0xFF1B5E20),
                        ),
                        const SizedBox(width: 8),
                        _kpiBox(
                          label: 'In Progress',
                          value: '$activeRequests',
                          bg: Colors.white,
                          fg: _navy,
                        ),
                        const SizedBox(width: 8),
                        _kpiBox(
                          label: 'Open Demands',
                          value: '${_requirements.length}',
                          bg: const Color(0xFFE0F2F1),
                          fg: const Color(0xFF004D40),
                        ),
                        const SizedBox(width: 8),
                        _kpiBox(
                          label: 'Completed',
                          value: '$completedCount',
                          bg: Colors.white,
                          fg: const Color(0xFF1F4E3A),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // NGO Quick Actions
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitleBar('NGO Operations'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _actionTile(
                        icon: Icons.inventory_2_outlined,
                        label: 'Review\nDonations',
                        color: _navy,
                        onTap: () => widget.onNavigate(1),
                      ),
                      const SizedBox(width: 10),
                      _actionTile(
                        icon: Icons.assignment_outlined,
                        label: 'Manage\nDemands',
                        color: const Color(0xFF1F4E3A),
                        onTap: () => widget.onNavigate(2),
                      ),
                      const SizedBox(width: 10),
                      _actionTile(
                        icon: Icons.campaign_outlined,
                        label: 'Publish\nCampaign',
                        color: _navy,
                        onTap: () => widget.onNavigate(3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _actionTile(
                        icon: Icons.warning_amber_outlined,
                        label: 'Disaster\nMode',
                        color: const Color(0xFFB91C1C),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (c) => DisasterModeManagerScreen(user: widget.user),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                      ),
                      const SizedBox(width: 10),
                      _actionTile(
                        icon: Icons.map_outlined,
                        label: 'Pickup\nMap',
                        color: const Color(0xFF0F4C5C),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (c) => Scaffold(
                              appBar: AppBar(
                                title: const Text('Pickup Locations & NGO Map'),
                                backgroundColor: _navy,
                                foregroundColor: Colors.white,
                              ),
                              body: DonationsMapScreen(user: widget.user),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _actionTile(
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

          // Incoming Donations Queue
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              child: Row(
                children: [
                  _sectionTitleBar('Incoming Donation Listings'),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => widget.onNavigate(1),
                    child: const Row(
                      children: [
                        Text('View All',
                            style: TextStyle(
                                fontSize: 12.5,
                                color: _navy,
                                fontWeight: FontWeight.w600)),
                        Icon(Icons.chevron_right, size: 16, color: _navy),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_isLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator(color: _navy)),
              ),
            )
          else if (_donations.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(Icons.inbox_outlined, size: 36, color: Colors.grey.shade500),
                        const SizedBox(height: 8),
                        const Text(
                          'No incoming donation listings yet.',
                          style: TextStyle(color: Color(0xFF4A6270), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (c, i) {
                  final d = _donations[i];
                  final status = (d['status'] ?? 'AVAILABLE').toString();
                  final isAvailable = status == 'AVAILABLE';
                  return Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBFD3E3)),
                    ),
                    child: ListTile(
                      onTap: () => widget.onNavigate(1),
                      leading: CircleAvatar(
                        backgroundColor: isAvailable
                            ? const Color(0xFFE8F5E9)
                            : const Color(0xFFE3EAF3),
                        child: Icon(
                          Icons.inventory_2_outlined,
                          color: isAvailable ? const Color(0xFF1B5E20) : _navy,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        d['title']?.toString() ?? 'Donation Item',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${d['donorName'] ?? 'Donor'} | ${d['category'] ?? 'General'} | ${d['weightKg'] ?? 1} kg',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF4A6270)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isAvailable
                              ? const Color(0xFFE8F5E9)
                              : const Color(0xFFE3EAF3),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isAvailable ? const Color(0xFF1B5E20) : _navy,
                          ),
                        ),
                      ),
                    ),
                  );
                },
                childCount: _donations.take(5).length,
              ),
            ),

          if (_events.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: _sectionTitleBar('Active Campaigns (${_events.length})'),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: _navy,
                      child: Icon(Icons.campaign_outlined, color: Colors.white, size: 20),
                    ),
                    title: Text(
                      _events.first['title']?.toString() ?? 'Campaign Drive',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      '${_events.first['eventDate'] ?? 'Ongoing'} | ${_events.first['address'] ?? 'Pune'}',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF4A6270)),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => widget.onNavigate(3),
                  ),
                ),
              ),
            ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _sectionTitleBar(String title) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 3.5,
            height: 16,
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F2530),
            ),
          ),
        ],
      );

  Widget _kpiBox({
    required String label,
    required String value,
    required Color bg,
    required Color fg,
  }) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: fg),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 9.8, fontWeight: FontWeight.w600, color: fg),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );

  Widget _actionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
      Expanded(
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFD3E3)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F2530),
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _NgoEventsAndMapTab extends StatefulWidget {
  final Map<String, dynamic> user;
  const _NgoEventsAndMapTab({required this.user});

  @override
  State<_NgoEventsAndMapTab> createState() => _NgoEventsAndMapTabState();
}

class _NgoEventsAndMapTabState extends State<_NgoEventsAndMapTab> {
  int _subIndex = 0;
  static const _tabs = ['Campaigns', 'Pickup Map', 'Achievements', 'NGO Directory'];
  static const Color _navy = Color(0xFF1F4E3A);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFBFD3E3))),
          ),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final active = _subIndex == i;
                return Padding(
                  padding: EdgeInsets.only(right: i < _tabs.length - 1 ? 8 : 0),
                  child: GestureDetector(
                    onTap: () => setState(() => _subIndex = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: active ? _navy : const Color(0xFFE5EDF4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: active ? _navy : const Color(0xFFBACFDE),
                        ),
                      ),
                      child: Text(
                        _tabs[i],
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : const Color(0xFF1B365D),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        Expanded(
          child: switch (_subIndex) {
            0 => NgoEventsFeed(user: widget.user),
            1 => DonationsMapScreen(user: widget.user),
            2 => NgoAchievementsScreen(user: widget.user),
            _ => NgoDirectoryScreen(user: widget.user),
          },
        ),
      ],
    );
  }
}

class _NgoProfileTab extends StatelessWidget {
  final Map<String, dynamic> user;
  final bool notificationsEnabled;
  final void Function(bool) onToggleNotifications;
  final void Function(Map<String, dynamic>) onUserUpdated;

  const _NgoProfileTab({
    required this.user,
    required this.notificationsEnabled,
    required this.onToggleNotifications,
    required this.onUserUpdated,
  });

  static const Color _navy = Color(0xFF1F4E3A);

  @override
  Widget build(BuildContext context) {
    final name = user['name']?.toString() ?? 'NGO Partner';
    final email = user['email']?.toString() ?? '';
    return SingleChildScrollView(
      child: Column(
        children: [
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
                  radius: 38,
                  backgroundColor: Colors.white,
                  child: Text(
                    name[0].toUpperCase(),
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFF2E7D32)),
                  ),
                ),
                const SizedBox(height: 12),
                Text(name,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(email,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12.5)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'VERIFIED NGO',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                        fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBFD3E3)),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit_note, color: _navy),
                    title: const Text('Edit NGO Public Profile'),
                    trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                    onTap: () async {
                      final updated = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (c) => EditNgoProfileScreen(user: user)),
                      );
                      if (updated is Map<String, dynamic>) onUserUpdated(updated);
                    },
                  ),
                  const Divider(indent: 56),
                  ListTile(
                    leading: const Icon(Icons.warning_amber_outlined, color: Color(0xFFB91C1C)),
                    title: const Text('Disaster Relief Broadcast Manager'),
                    trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (c) => DisasterModeManagerScreen(user: user),
                      ),
                    ),
                  ),
                  const Divider(indent: 56),
                  ListTile(
                    leading: const Icon(Icons.assessment_outlined, color: Color(0xFF1F4E3A)),
                    title: const Text('NGO Impact Report'),
                    trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (c) => ImpactDashboardScreen(user: user),
                      ),
                    ),
                  ),
                  const Divider(indent: 56),
                  SwitchListTile(
                    secondary: Icon(
                      notificationsEnabled
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_off_outlined,
                      color: notificationsEnabled ? _navy : Colors.grey,
                    ),
                    title: const Text('In-App Notifications'),
                    subtitle: Text(notificationsEnabled ? 'Enabled' : 'Muted'),
                    value: notificationsEnabled,
                    activeThumbColor: _navy,
                    onChanged: onToggleNotifications,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBFD3E3)),
              ),
              child: ListTile(
                leading: const Icon(Icons.logout, color: Color(0xFFB91C1C)),
                title: const Text('Sign Out',
                    style: TextStyle(color: Color(0xFFB91C1C), fontWeight: FontWeight.w600)),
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
}

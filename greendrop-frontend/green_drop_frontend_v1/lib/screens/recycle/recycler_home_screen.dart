import 'dart:convert';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/greendrop_native_logo.dart';
import '../../widgets/notification_center_modal.dart';
import '../auth/auth_screen.dart';
import '../chatbot/chatbot_screen.dart';
import '../dashboard/impact_dashboard_screen.dart';
import '../map/donations_map_screen.dart';
import 'recycle_tier_screen.dart';

// Dedicated Recycler Collection Hub (Executive Deep Slate-Teal theme)
class RecyclerHomeScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final int initialIndex;
  const RecyclerHomeScreen({super.key, required this.user, this.initialIndex = 0});

  @override
  State<RecyclerHomeScreen> createState() => _RecyclerHomeScreenState();
}

class _RecyclerHomeScreenState extends State<RecyclerHomeScreen> {
  static const Color _teal = Color(0xFF1F4E3A);
  static const Color _tealDeep = Color(0xFF173B2B);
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
            backgroundColor: _teal,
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
        return _RecyclerDashboard(
          user: widget.user,
          onNavigate: (i) => setState(() => _currentIndex = i),
          onOpenChat: _openAiChat,
        );
      case 1:
        return RecycleTierScreen(user: widget.user);
      case 2:
        return DonationsMapScreen(user: widget.user);
      case 3:
        return ImpactDashboardScreen(user: widget.user);
      case 4:
        return _RecyclerProfileTab(
          user: widget.user,
          notificationsEnabled: _notificationsEnabled,
          onToggleNotifications: (v) => setState(() => _notificationsEnabled = v),
        );
      default:
        return _RecyclerDashboard(
          user: widget.user,
          onNavigate: (i) => setState(() => _currentIndex = i),
          onOpenChat: _openAiChat,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF7FE),
      appBar: AppBar(
        backgroundColor: _teal,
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
                'RECYCLER HUB',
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
                      border: Border.all(color: _tealDeep, width: 1.5),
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
                foregroundColor: _teal,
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
              selectedIcon: Icon(Icons.dashboard, color: _teal),
              label: 'Hub',
            ),
            NavigationDestination(
              icon: Icon(Icons.recycling_outlined),
              selectedIcon: Icon(Icons.recycling, color: _teal),
              label: 'Batches',
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map, color: _teal),
              label: 'Map',
            ),
            NavigationDestination(
              icon: Icon(Icons.assessment_outlined),
              selectedIcon: Icon(Icons.assessment, color: _teal),
              label: 'Impact',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: _teal),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _RecyclerDashboard extends StatefulWidget {
  final Map<String, dynamic> user;
  final void Function(int) onNavigate;
  final VoidCallback onOpenChat;

  const _RecyclerDashboard({
    required this.user,
    required this.onNavigate,
    required this.onOpenChat,
  });

  @override
  State<_RecyclerDashboard> createState() => _RecyclerDashboardState();
}

class _RecyclerDashboardState extends State<_RecyclerDashboard> {
  static const Color _teal = Color(0xFF1F4E3A);

  List<dynamic> _batches = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBatches();
  }

  Future<void> _loadBatches() async {
    try {
      final res = await ApiService.get('/donations/nearby');
      if (res.statusCode == 200 && mounted) {
        final all = jsonDecode(res.body)['data'] as List<dynamic>? ?? [];
        final recycleItems = all.where((item) {
          final isRecycle = item['isRecycleItem'] == true;
          final cat = (item['category'] ?? '').toString().toLowerCase();
          return isRecycle ||
              cat.contains('recycle') ||
              cat.contains('scrap') ||
              cat.contains('e-waste');
        }).toList();
        setState(() {
          _batches = recycleItems;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user['name']?.toString() ?? 'Certified Recycler';
    final availableCount = _batches.where((b) => b['status'] == 'AVAILABLE').length;
    final requestedCount = _batches
        .where((b) => b['status'] == 'REQUESTED' || b['status'] == 'ACCEPTED')
        .length;
    final completedWeight = _batches
        .where((b) => b['status'] == 'COMPLETED')
        .fold<double>(0, (sum, b) => sum + ((b['weightKg'] as num?)?.toDouble() ?? 0));

    return RefreshIndicator(
      color: _teal,
      onRefresh: _loadBatches,
      child: CustomScrollView(
        slivers: [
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
                      Icon(Icons.recycling, color: Colors.white, size: 17),
                      SizedBox(width: 6),
                      Text(
                        'CERTIFIED ZERO-LANDFILL RECYCLER',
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
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Review available scrap batches, schedule pickups, and verify QR handovers.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Metrics Card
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
                          'Collection Overview',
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
                          bg: const Color(0xFFE0F2F1),
                          fg: const Color(0xFF004D40),
                        ),
                        const SizedBox(width: 8),
                        _kpiBox(
                          label: 'Active Pickups',
                          value: '$requestedCount',
                          bg: Colors.white,
                          fg: _teal,
                        ),
                        const SizedBox(width: 8),
                        _kpiBox(
                          label: 'Recycled (kg)',
                          value: completedWeight.toStringAsFixed(1),
                          bg: const Color(0xFFE8F5E9),
                          fg: const Color(0xFF1B5E20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Quick Actions
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitleBar('Recycler Workspace'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _actionTile(
                        icon: Icons.recycling_outlined,
                        label: 'Scrap\nBatches',
                        color: _teal,
                        onTap: () => widget.onNavigate(1),
                      ),
                      const SizedBox(width: 10),
                      _actionTile(
                        icon: Icons.map_outlined,
                        label: 'Pickup\nMap',
                        color: const Color(0xFF1B365D),
                        onTap: () => widget.onNavigate(2),
                      ),
                      const SizedBox(width: 10),
                      _actionTile(
                        icon: Icons.assessment_outlined,
                        label: 'Impact\nReport',
                        color: const Color(0xFF1F4E3A),
                        onTap: () => widget.onNavigate(3),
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

          // Recent Recyclable Batches
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              child: Row(
                children: [
                  _sectionTitleBar('Available Material Batches'),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => widget.onNavigate(1),
                    child: const Row(
                      children: [
                        Text('View All',
                            style: TextStyle(
                                fontSize: 12.5,
                                color: _teal,
                                fontWeight: FontWeight.w600)),
                        Icon(Icons.chevron_right, size: 16, color: _teal),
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
                child: Center(child: CircularProgressIndicator(color: _teal)),
              ),
            )
          else if (_batches.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        const Icon(Icons.recycling_outlined, size: 40, color: Color(0xFF0F4C5C)),
                        const SizedBox(height: 10),
                        const Text(
                          'No recyclable scrap batches posted yet.',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F2530),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Check the Batches tab for updates or pull to refresh.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Color(0xFF4A6270)),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: _teal),
                          onPressed: () => widget.onNavigate(1),
                          child: const Text('Open Batches Hub'),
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
                  final b = _batches[i];
                  final status = (b['status'] ?? 'AVAILABLE').toString();
                  return Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFB2DFDB)),
                    ),
                    child: ListTile(
                      onTap: () => widget.onNavigate(1),
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE0F2F1),
                        child: Icon(Icons.recycling, color: Color(0xFF004D40), size: 20),
                      ),
                      title: Text(
                        b['title']?.toString() ?? 'Recyclable Batch',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      subtitle: Text(
                        '${b['category'] ?? 'Recycle'} | ${b['weightKg'] ?? 1} kg | Qty: ${b['quantity'] ?? '1 lot'}',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF4A6270)),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2F1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF004D40),
                          ),
                        ),
                      ),
                    ),
                  );
                },
                childCount: _batches.take(5).length,
              ),
            ),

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
              color: _teal,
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
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: fg),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg),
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
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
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
                      fontSize: 10.5,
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

class _RecyclerProfileTab extends StatelessWidget {
  final Map<String, dynamic> user;
  final bool notificationsEnabled;
  final void Function(bool) onToggleNotifications;

  const _RecyclerProfileTab({
    required this.user,
    required this.notificationsEnabled,
    required this.onToggleNotifications,
  });

  static const Color _teal = Color(0xFF1F4E3A);

  @override
  Widget build(BuildContext context) {
    final name = user['name']?.toString() ?? 'EcoGreen Upcyclers';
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
                    'CERTIFIED RECYCLER',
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
                    leading: const Icon(Icons.assessment_outlined, color: _teal),
                    title: const Text('Recycling Impact Dashboard'),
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
                      color: notificationsEnabled ? _teal : Colors.grey,
                    ),
                    title: const Text('In-App Notifications'),
                    subtitle: Text(notificationsEnabled ? 'Enabled' : 'Muted'),
                    value: notificationsEnabled,
                    activeThumbColor: _teal,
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

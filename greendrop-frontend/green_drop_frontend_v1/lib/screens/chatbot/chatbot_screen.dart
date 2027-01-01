import 'dart:convert';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _ctrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();

  static const String _welcomeMessage =
      'Welcome to the GreenDrop AI Assistant.\n\n'
      'I can help you with:\n'
      '- Posting donations and scheduling pickups\n'
      '- Finding nearby verified NGOs on the map\n'
      '- 80G tax exemption receipts and legal verification\n'
      '- 2-way QR / passcode handover\n'
      '- Porter, Uber Connect, Zepto, or Blinkit courier dispatch\n'
      '- Zero-landfill recycling and disaster relief drives';

  final List<Map<String, String>> _messages = [
    {'sender': 'bot', 'text': _welcomeMessage, 'time': 'Now'},
  ];

  final List<String> _quickPrompts = [
    'How do I find nearby NGOs on the map?',
    'How do 80G Tax Receipts work?',
    'What is the 2-Way Passcode Handshake?',
    'How to dispatch Porter or Uber Courier?',
    'How to respond to NGO Demand Requests?',
    'How does Disaster Relief Mode work?',
    'How can Admin view NGO legal documents?',
    'How do I post a donation or recyclable item?',
  ];

  bool _isThinking = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _formatNow() {
    final now = TimeOfDay.now();
    final hour = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _getLocalKnowledgeReply(String rawQuery) {
    final q = rawQuery.toLowerCase();

    if (q.contains('map') ||
        q.contains('nearby') ||
        q.contains('location') ||
        q.contains('office') ||
        q.contains('direction') ||
        q.contains('find ngo')) {
      return 'Finding Nearby NGOs on the Map:\n'
          '1. Open the Home tab and tap "Nearby NGOs", or go to Events > Map, or Profile > Nearby NGOs - Map View.\n'
          '2. Use the search bar to filter NGOs by name or area (e.g., Kothrud, Deccan, Warje, Viman Nagar).\n'
          '3. Use the filter chips (All / NGOs / Pickups) to switch between verified NGO offices and active donation pickups.\n'
          '4. Tap any NGO card in the list below the map to zoom directly to its pin, then tap the pin to view its full profile, call the office, or open Google Maps directions.';
    }

    if (q.contains('80g') || q.contains('tax') || q.contains('receipt') || q.contains('deduction')) {
      return '80G Tax Exemption Receipts:\n'
          '1. Donate items to a verified NGO that holds active 80G approval.\n'
          '2. Complete the physical handover using the 6-digit QR / passcode verification.\n'
          '3. After completion, the transaction is logged in your Impact Dashboard with the NGO details so you can claim eligible tax deductions under Section 80G.\n'
          'Note: Only Admin accounts can inspect original 80G, 12A, and Trust Deed files for security.';
    }

    if (q.contains('admin') && (q.contains('doc') || q.contains('legal') || q.contains('proof') || q.contains('80g') || q.contains('12a') || q.contains('trust'))) {
      return 'Admin Legal Document Verification:\n'
          '1. Sign in with an authorized Admin account.\n'
          '2. Open Profile > Admin Panel > Users & Proofs.\n'
          '3. Expand any NGO entry to inspect its Darpan ID, registered office address, Trust Deed, 80G Tax Exemption certificate, and 12A Registration certificate.\n'
          '4. Admins can also review user reports under Reports & Moderation and issue warnings or remove non-compliant accounts.';
    }

    if (q.contains('demand') || q.contains('requirement') || q.contains('offer help') || q.contains('urgent need')) {
      return 'NGO Demands Board:\n'
          '1. Open the Donate tab and switch to "NGO Demands Board".\n'
          '2. Browse active item requests posted by verified NGOs, sorted by urgency (Low, Medium, High, Critical).\n'
          '3. As a Donor, tap "I Want to Help / Offer Support", enter your phone number and message, and submit.\n'
          '4. The NGO receives your offer immediately under "View Helpful Donors" and can call or email you to coordinate delivery.';
    }

    if (q.contains('passcode') || q.contains('qr') || q.contains('code') || q.contains('handshake') || q.contains('verify')) {
      return '2-Way QR & Passcode Handshake:\n'
          '1. Once a Donor accepts an NGO or Recycler request, a unique 6-digit verification code and QR pass are unlocked.\n'
          '2. The NGO volunteer shows the QR Pass screen at doorstep pickup.\n'
          '3. The Donor scans the QR code or enters the 6-digit passcode manually to verify the collection.\n'
          '4. Once verified, the Donor confirms handover and the item moves into Impact History automatically.';
    }

    if (q.contains('courier') || q.contains('porter') || q.contains('uber') || q.contains('zepto') || q.contains('blinkit') || q.contains('delivery')) {
      return 'External Courier Dispatch:\n'
          '1. After an NGO accepts a donation request, tap "Use External Porter Service (Uber / Zepto / Blinkit)" on the donation card.\n'
          '2. Choose your preferred courier partner (Porter, Uber Connect, Zepto Express, or Blinkit Flash).\n'
          '3. Select the vehicle size (2-Wheeler Bike, 3-Wheeler Auto Cargo, or 8ft Mini Pickup Truck) and add optional driver notes.\n'
          '4. Tap Dispatch to assign a rider with live tracking reference, driver phone, and ETA shown directly on the listing.';
    }

    if (q.contains('disaster') || q.contains('emergency') || q.contains('flood') || q.contains('crisis') || q.contains('ticker') || q.contains('relief')) {
      return 'Emergency Disaster Relief Mode:\n'
          '1. NGOs open Profile > Disaster Relief Broadcast Manager.\n'
          '2. Select the disaster type, explain the ground situation, list urgently needed materials, and set the drop-off hub address.\n'
          '3. Toggle Emergency Disaster Mode ON to broadcast a high-priority red alert banner across donor feeds and auto-create a high-urgency Demand Board entry.\n'
          '4. Donors can tap "Needs" on the banner to immediately offer emergency supplies.';
    }

    if (q.contains('recycle') || q.contains('scrap') || q.contains('upcycle') || q.contains('e-waste') || q.contains('landfill')) {
      return 'Zero-Landfill Recycle & Upcycle Hub:\n'
          '1. Open the Recycle tab from the bottom navigation bar.\n'
          '2. Donors tap "Post Recycling Material", choose the material category (Paper, Textiles, E-Waste, Glass, Metal, Plastics, Organic), add weight/quantity, photos, and pickup address.\n'
          '3. Certified Recyclers browse batches, filter by category, and send a pickup request.\n'
          '4. After Donor acceptance, chat, pickup location, and 2-way QR handover unlock to complete recycling.';
    }

    if (q.contains('donate') || q.contains('post') || q.contains('list') || q.contains('item')) {
      return 'How to Post a Donation:\n'
          '1. Open the Donate tab and tap the "Post Item" button in the bottom-right corner.\n'
          '2. Enter the item title, category, condition, estimated weight (kg), and pickup address.\n'
          '3. Attach photos from your gallery or paste an image URL.\n'
          '4. Tap "Publish Donation Listing" so nearby verified NGOs can view and request your item.';
    }

    if (q.contains('event') || q.contains('campaign') || q.contains('drive')) {
      return 'Community Events & Drives:\n'
          '1. Open the Events tab to browse upcoming collection drives posted by verified NGOs.\n'
          '2. Each listing shows the date, operating hours, days, venue address (with Google Maps link), and target goods needed.\n'
          '3. NGOs can tap "Publish New Campaign" to announce a drive with full schedule details.';
    }

    if (q.contains('impact') || q.contains('badge') || q.contains('co2') || q.contains('water') || q.contains('history')) {
      return 'Environmental Impact Dashboard:\n'
          '1. Open Home > Your Personal Impact > Details, or Profile > My Impact Dashboard.\n'
          '2. Track items diverted from landfills, estimated CO2 emissions saved, and water conserved.\n'
          '3. Unlock milestone badges (Eco Novice, Waste Defender, Carbon Hero, Zero Waste Champion) and inspect your full activity history log.';
    }

    if (q.contains('chat') || q.contains('message') || q.contains('contact')) {
      return 'Direct 1-on-1 Chat:\n'
          'Once a Donor accepts a pickup request from an NGO or Recycler, both parties can tap "1-on-1 Chat" on the listing card to coordinate pickup timing, directions, and handover details safely. Messages auto-refresh every 3 seconds.';
    }

    if (q.contains('ngo') || q.contains('directory') || q.contains('verified') || q.contains('review') || q.contains('rating')) {
      return 'Verified NGO Directory & Profiles:\n'
          '1. Go to Events > NGO Directory to search verified NGOs by name, city, or email.\n'
          '2. Tap any NGO to open its public profile with mission details, office headquarters, contact phone, official social channels, and community ratings.\n'
          '3. Donors can submit star ratings and written reviews; all other users can submit star ratings.';
    }

    if (q.contains('hi') || q.contains('hello') || q.contains('hey') || q.contains('help') || q.contains('thanks') || q.contains('thank you')) {
      return 'Hello! I am here to help you navigate GreenDrop. Try asking about:\n'
          '- Finding nearby NGOs on the map\n'
          '- Posting a donation or scrap batch\n'
          '- 80G tax receipts or QR verification\n'
          '- Courier dispatch (Porter / Uber Connect)\n'
          '- NGO Demands Board or Disaster Relief Mode';
    }

    return 'I can help with anything on GreenDrop. Here are the main areas you can ask about:\n'
        '- Nearby NGOs & Map directions\n'
        '- Posting Donations & NGO Demands Board\n'
        '- 2-Way QR / Passcode Handshake\n'
        '- Courier Dispatch (Porter, Uber Connect, Zepto, Blinkit)\n'
        '- Zero-Landfill Recycling & Impact Dashboard\n'
        '- 80G Tax Receipts, Disaster Relief, & Admin Verification\n\n'
        'Try tapping one of the quick-topic chips above or rephrasing your question.';
  }

  Widget _buildFormattedText(String text, bool isBot) {
    final cleanText = text.replaceAll('**', '').replaceAll('*', '-');
    return SelectableText(
      cleanText,
      style: TextStyle(
        color: isBot ? const Color(0xFF0F2530) : Colors.white,
        fontSize: 13.2,
        height: 1.48,
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearChat() {
    setState(() {
      _messages
        ..clear()
        ..add({'sender': 'bot', 'text': _welcomeMessage, 'time': _formatNow()});
    });
  }

  Future<void> _handleUserQuery(String text) async {
    final userQuery = text.trim();
    if (userQuery.isEmpty || _isThinking) return;

    _ctrl.clear();
    setState(() {
      _messages.add({'sender': 'user', 'text': userQuery, 'time': _formatNow()});
      _isThinking = true;
    });
    _scrollToBottom();

    String reply = '';

    // 1. Try backend AI endpoint first (uses Gemini if configured, or server knowledge base)
    try {
      final res = await ApiService.post('/chatbot/gemini', {'prompt': userQuery})
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final serverReply = data['reply']?.toString().trim() ?? '';
        if (data['success'] == true && serverReply.isNotEmpty) {
          reply = serverReply;
        }
      }
    } catch (_) {
      // Backend offline or timed out — use local knowledge engine below.
    }

    // 2. Seamless local knowledge fallback so the assistant always answers accurately
    if (reply.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      reply = _getLocalKnowledgeReply(userQuery);
    }

    if (!mounted) return;
    setState(() {
      _isThinking = false;
      _messages.add({'sender': 'bot', 'text': reply, 'time': _formatNow()});
    });
    _scrollToBottom();
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEDF7FE),
      child: Column(
        children: [
          // Quick prompts carousel (light green container preserved)
          Container(
            height: 50,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5E9),
              border: Border(bottom: BorderSide(color: Color(0xFFC8E6C9))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    itemCount: _quickPrompts.length,
                    itemBuilder: (c, i) {
                      final prompt = _quickPrompts[i];
                      return Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: ActionChip(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF43A047)),
                          label: Text(
                            prompt,
                            style: const TextStyle(
                              fontSize: 11.2,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1B5E20),
                            ),
                          ),
                          onPressed: _isThinking ? null : () => _handleUserQuery(prompt),
                        ),
                      );
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Clear conversation',
                  icon: const Icon(Icons.refresh, color: Color(0xFF1B5E20), size: 20),
                  onPressed: _isThinking ? null : _clearChat,
                ),
              ],
            ),
          ),

          // Chat messages list
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(14),
              itemCount: _messages.length + (_isThinking ? 1 : 0),
              itemBuilder: (c, i) {
                if (_isThinking && i == _messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFCFE4F3)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Preparing response...',
                            style: TextStyle(fontSize: 12.5, color: Color(0xFF4A6270)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final m = _messages[i];
                final isBot = m['sender'] == 'bot';
                final time = m['time'] ?? '';

                return Align(
                  alignment: isBot ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isBot ? Colors.white : const Color(0xFF1F4E3A),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(14),
                        topRight: const Radius.circular(14),
                        bottomLeft: isBot ? Radius.zero : const Radius.circular(14),
                        bottomRight: isBot ? const Radius.circular(14) : Radius.zero,
                      ),
                      border: isBot ? Border.all(color: const Color(0xFFCFE4F3)) : null,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F2530).withValues(alpha: 0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment:
                          isBot ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isBot) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  'assets/images/ai_chat_icon.png',
                                  height: 22,
                                  width: 22,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const CircleAvatar(
                                    radius: 11,
                                    backgroundColor: Color(0xFFE8F5E9),
                                    child: Icon(Icons.smart_toy_outlined,
                                        size: 14, color: Color(0xFF2E7D32)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: _buildFormattedText(m['text'] ?? '', isBot),
                            ),
                          ],
                        ),
                        if (time.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            time,
                            style: TextStyle(
                              fontSize: 10,
                              color: isBot ? const Color(0xFF6B808E) : Colors.white70,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Input bar
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFCFE4F3))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _handleUserQuery,
                    decoration: InputDecoration(
                      hintText: 'Ask the GreenDrop Assistant...',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFFC5DDED)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: _isThinking ? Colors.grey.shade400 : const Color(0xFF1F4E3A),
                  child: IconButton(
                    tooltip: 'Send message',
                    icon: const Icon(Icons.send, color: Colors.white, size: 18),
                    onPressed: _isThinking ? null : () => _handleUserQuery(_ctrl.text),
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

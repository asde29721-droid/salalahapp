import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/call_model.dart';
import '../../services/call_service.dart';
import '../../services/contacts_sync_service.dart';
import '../../widgets/chat/chats_tab_view.dart';
import '../../widgets/chat/salalah_special_bar.dart';
import '../calls/call_screen.dart';
import '../calls/calls_tab_view.dart';
import 'chat_settings_screen.dart';
import 'select_contact_screen.dart';

class SalalahChatScreen extends StatefulWidget {
  final String? currentUserId;
  final String? currentUserName;

  const SalalahChatScreen({
    super.key,
    this.currentUserId,
    this.currentUserName,
  });

  @override
  State<SalalahChatScreen> createState() => _SalalahChatScreenState();
}

class _SalalahChatScreenState extends State<SalalahChatScreen> {
  static const String _youtubeMobileUrl = 'https://m.youtube.com';

  bool _isYoutubeOpen = false;
  int _selectedNavIndex = 0;
  int _selectedFilter = 0;
  final TextEditingController _searchCtrl = TextEditingController();
  late final WebViewController _youtubeController;

  final CallService _callService = CallService();
  StreamSubscription<CallModel?>? _incomingCallSub;
  String? _activeIncomingCallId;

  String get _activeUserId {
    final passed = widget.currentUserId?.trim() ?? '';
    if (passed.isNotEmpty) return passed;
    return FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
  }

  String get _activeUserName {
    final passed = widget.currentUserName?.trim() ?? '';
    if (passed.isNotEmpty) return passed;
    final displayName =
        FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;
    return 'مستخدم صلالة';
  }

  @override
  void initState() {
    super.initState();
    _youtubeController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(_youtubeMobileUrl));
    _listenForIncomingCalls();
    _syncDeviceContacts();
  }

  Future<void> _syncDeviceContacts() async {
    try {
      await ContactsSyncService.instance.syncContacts();
      if (mounted) setState(() {});
    } catch (_) {
      // تجاهل أخطاء الأذونات بصمت عند التشغيل الأول
    }
  }

  void _listenForIncomingCalls() {
    _incomingCallSub = _callService.watchIncomingCall().listen((incomingCall) {
      if (!mounted || incomingCall == null) return;
      if (_activeIncomingCallId == incomingCall.callId) return;

      _activeIncomingCallId = incomingCall.callId;
      Navigator.of(context)
          .push(
        MaterialPageRoute(
          builder: (_) => CallScreen(call: incomingCall, isIncoming: true),
        ),
      )
          .then((_) {
        _activeIncomingCallId = null;
      });
    });
  }

  @override
  void dispose() {
    _incomingCallSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showNotice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _handleMenu(String value) {
    if (value == 'settings') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ChatSettingsScreen()),
      );
      return;
    }
    const labels = {
      'new_group': 'مجموعة جديدة — قيد التجهيز في المرحلة 6',
      'new_broadcast': 'رسالة جماعية جديدة — قيد التجهيز',
      'linked_devices': 'الأجهزة المرتبطة — قيد التجهيز',
      'starred': 'الرسائل المميزة بنجمة — قيد التجهيز',
    };
    _showNotice(labels[value] ?? '');
  }

  Widget _buildTabPlaceholder(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: SalalahTheme.waGreenBright),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60, fontSize: 13.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_selectedNavIndex == 1) {
      return _buildTabPlaceholder(
        Icons.donut_large_rounded,
        'المستجدات',
        'ستُفعّل الحالات والقنوات في المرحلة 7',
      );
    }
    if (_selectedNavIndex == 2) {
      return _buildTabPlaceholder(
        Icons.groups_rounded,
        'المجتمعات',
        'ستُفعّل المجموعات والمجتمعات في المرحلة 6',
      );
    }
    if (_selectedNavIndex == 3) {
      return CallsTabView(currentUserName: _activeUserName);
    }
    return ChatsTabView(
      activeUserId: _activeUserId,
      searchController: _searchCtrl,
      selectedFilter: _selectedFilter,
      onFilterChanged: (i) => setState(() => _selectedFilter = i),
      onSearchChanged: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['صلالة شات', 'المستجدات', 'المجتمعات', 'المكالمات'];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: SalalahTheme.bgDark,
        appBar: AppBar(
          backgroundColor: SalalahTheme.surfaceDark,
          elevation: 2,
          title: Text(
            titles[_selectedNavIndex],
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'الكاميرا',
              icon: const Icon(Icons.camera_alt_outlined, color: Colors.white),
              onPressed: () => _showNotice('الكاميرا السريعة قيد التفعيل'),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              color: SalalahTheme.surfaceDark,
              onSelected: _handleMenu,
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'new_group',
                  child: Text('مجموعة جديدة',
                      style: TextStyle(color: Colors.white)),
                ),
                PopupMenuItem(
                  value: 'new_broadcast',
                  child: Text('رسالة جماعية جديدة',
                      style: TextStyle(color: Colors.white)),
                ),
                PopupMenuItem(
                  value: 'linked_devices',
                  child: Text('الأجهزة المرتبطة',
                      style: TextStyle(color: Colors.white)),
                ),
                PopupMenuItem(
                  value: 'starred',
                  child: Text('الرسائل المميزة بنجمة',
                      style: TextStyle(color: Colors.white)),
                ),
                PopupMenuItem(
                  value: 'settings',
                  child: Text('الإعدادات',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            SalalahSpecialBar(
              isYoutubeOpen: _isYoutubeOpen,
              onToggleYoutube: () =>
                  setState(() => _isYoutubeOpen = !_isYoutubeOpen),
            ),
            if (_isYoutubeOpen)
              SalalahYoutubePanel(
                controller: _youtubeController,
                onClose: () => setState(() => _isYoutubeOpen = false),
              ),
            Expanded(child: _buildBody()),
          ],
        ),
        floatingActionButton: _selectedNavIndex == 0
            ? FloatingActionButton(
                backgroundColor: SalalahTheme.waGreenBright,
                tooltip: 'دردشة جديدة',
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SelectContactScreen(),
                    ),
                  );
                  if (mounted) setState(() {});
                },
                child: const Icon(Icons.chat_rounded, color: Colors.black),
              )
            : null,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedNavIndex,
          backgroundColor: SalalahTheme.surfaceDark,
          selectedItemColor: SalalahTheme.waGreenBright,
          unselectedItemColor: Colors.white60,
          type: BottomNavigationBarType.fixed,
          onTap: (i) => setState(() => _selectedNavIndex = i),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_rounded),
              label: 'الدردشات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.donut_large_rounded),
              label: 'المستجدات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_rounded),
              label: 'المجتمعات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.call_rounded),
              label: 'المكالمات',
            ),
          ],
        ),
      ),
    );
  }
}

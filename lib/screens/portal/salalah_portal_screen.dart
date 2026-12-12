import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/screens/accounting/accounting_home_screen.dart';
import 'package:salalahapp/screens/chat/salalah_chat_screen.dart';
import 'package:salalahapp/screens/public_hub/public_hub_data.dart';
import 'package:salalahapp/screens/public_hub/public_hub_models.dart';
import 'package:salalahapp/screens/public_hub/public_hub_screens.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/auth_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';
import 'package:salalahapp/widgets/portal/portal_chrome_widgets.dart';
import 'package:salalahapp/widgets/portal/portal_sections_view.dart';
import 'package:salalahapp/widgets/portal/portal_visual_components.dart';

export 'salalah_auth_screen.dart';

class SalalahPortalScreen extends StatefulWidget {
  final User user;
  final List<AccountNode> defaultAccounts;
  final Map<AppCurrency, double> defaultRatesToYer;

  const SalalahPortalScreen({
    super.key,
    required this.user,
    required this.defaultAccounts,
    required this.defaultRatesToYer,
  });

  @override
  State<SalalahPortalScreen> createState() => _SalalahPortalScreenState();
}

class _SalalahPortalScreenState extends State<SalalahPortalScreen> {
  final AuthService _authService = AuthService.instance;
  final AccountingService _accountingService = AccountingService();
  late final FirestoreAccountingService _firestoreService =
      FirestoreAccountingService(engine: _accountingService);
  final ScrollController _scrollController = ScrollController();

  bool _isOpeningAccounting = false;

  String get _displayName {
    final name = (widget.user.displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final email = (widget.user.email ?? '').trim();
    if (email.contains('@')) return email.split('@').first;
    return 'أبو سالم';
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openAccounting() async {
    if (_isOpeningAccounting) return;
    setState(() => _isOpeningAccounting = true);
    try {
      final profile = await _authService.fetchAccessProfile(widget.user);
      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AccountingHomeScreen(
            companyId: profile.companyId,
            companyName: profile.companyName,
            accountingService: _accountingService,
            firestoreService: _firestoreService,
            initialAccounts: widget.defaultAccounts,
            initialExchangeRatesToYer: widget.defaultRatesToYer,
            currentRole: profile.role,
            actorName: profile.displayName,
            actorId: profile.uid,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isOpeningAccounting = false);
    }
  }

  void _openChat() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SalalahChatScreen()),
    );
  }

  void _openAudioHub(String title, List<PublicMediaChannel> channels) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicAudioChannelsScreen(
          title: title,
          channels: channels,
        ),
      ),
    );
  }

  void _openAdhkar() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PublicAdhkarScreen()),
    );
  }

  void _showNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: PortalColors.cardDark,
        content: Text(
          message,
          style: const TextStyle(color: PortalColors.goldLight),
        ),
      ),
    );
  }

  void _openProfileSheet() {
    showPortalProfileSheet(
      context: context,
      displayName: _displayName,
      email: (widget.user.email ?? '').trim(),
      onSignOut: () async => _authService.signOut(),
    );
  }

  void _onBottomNavTap(int index) {
    switch (index) {
      case 0:
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
        break;
      case 1:
        _openChat();
        break;
      case 2:
        _openAccounting();
        break;
      case 3:
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
          );
        }
        break;
      case 4:
        _openProfileSheet();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: PortalColors.bgDark,
        bottomNavigationBar: PortalBottomNavBar(onTap: _onBottomNavTap),
        body: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.topCenter,
                    radius: 1.25,
                    colors: [Color(0xFF1A160D), PortalColors.bgDark],
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: CustomPaint(
                painter: IslamicPatternPainter(
                  color: Color(0x0FD4AF37),
                  spacing: 54,
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  PortalTopHeader(
                    displayName: _displayName,
                    onSettingsTap: _openProfileSheet,
                  ),
                  Expanded(
                    child: PortalSectionsView(
                      scrollController: _scrollController,
                      isOpeningAccounting: _isOpeningAccounting,
                      onOpenChat: _openChat,
                      onOpenAccounting: _openAccounting,
                      onOpenQuran: () => _openAudioHub(
                        'قنوات القرآن الكريم',
                        PublicHubData.quranChannels,
                      ),
                      onOpenAdhkar: _openAdhkar,
                      onOpenSermons: () => _openAudioHub(
                        'أحاديث ومواعظ',
                        PublicHubData.sermonsChannels,
                      ),
                      onOpenWorldRadio: () => _openAudioHub(
                        'راديو العالم',
                        PublicHubData.worldRadioChannels,
                      ),
                      onOpenExchangeRates: () => _showNotice(
                        'خدمة أسعار الصرف العالمية تُفعّل في المرحلة 9.5',
                      ),
                      onOpenWorldClock: () => _showNotice(
                        'خدمة توقيت العالم تُفعّل في المرحلة 9.5',
                      ),
                      onAddServiceTap: () => _showNotice(
                        'مساحة مخصصة لإضافة خدماتك القادمة',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

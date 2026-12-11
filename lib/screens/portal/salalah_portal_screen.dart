import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/screens/accounting/accounting_home_screen.dart';
import 'package:salalahapp/screens/chat/salalah_chat_screen.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/auth_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';
import 'package:salalahapp/widgets/portal/luxury_portal_card.dart';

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
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldLight = Color(0xFFEBD07A);
  static const Color _waGreen = Color(0xFF25D366);

  final AuthService _authService = AuthService.instance;
  final AccountingService _accountingService = AccountingService();
  late final FirestoreAccountingService _firestoreService =
      FirestoreAccountingService(engine: _accountingService);

  bool _isOpeningAccounting = false;

  String get _displayName {
    final name = (widget.user.displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final email = (widget.user.email ?? '').trim();
    if (email.contains('@')) return email.split('@').first;
    return 'أبو سالم';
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
      MaterialPageRoute(
        builder: (_) => const SalalahChatScreen(),
      ),
    );
  }

  Widget _buildOrnamentDivider() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, _gold.withOpacity(0.65)],
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Icon(Icons.diamond_outlined, color: _gold, size: 16),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_gold.withOpacity(0.65), Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topCenter,
              radius: 1.2,
              colors: [Color(0xFF1A1710), _bgDark],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF1A1C22),
                                  border: Border.all(color: _gold, width: 1.6),
                                ),
                                child: const Icon(
                                  Icons.person_rounded,
                                  color: _goldLight,
                                  size: 26,
                                ),
                              ),
                              Positioned(
                                bottom: 1,
                                left: 1,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: _waGreen,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _bgDark,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مرحباً، $_displayName',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _waGreen.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _waGreen.withOpacity(0.5),
                                    width: 0.7,
                                  ),
                                ),
                                child: const Text(
                                  '● متصل الآن',
                                  style: TextStyle(
                                    color: _waGreen,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: _authService.signOut,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_goldLight, Color(0xFFB58E24)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: _gold.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                color: _bgDark,
                                size: 16,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'تسجيل الخروج',
                                style: TextStyle(
                                  color: _bgDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildOrnamentDivider(),
                  const SizedBox(height: 14),
                  const Text(
                    'صلالة للمحاسبة والشات',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _goldLight,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'منظومة مالية دولية (IFRS / IAS) وتواصل فوري للأعمال',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  _buildOrnamentDivider(),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: LuxuryPortalCard(
                            title: 'صلالة شات',
                            subtitle: 'التواصل الفوري\nوالمحادثات المباشرة',
                            icon: Icons.chat_bubble_rounded,
                            borderColor: _waGreen,
                            bgGradient: const [
                              Color(0xFF0E2D24),
                              Color(0xFF0A1614),
                            ],
                            features: const [
                              'محادثات فورية',
                              'تواصل آمن',
                              'إرفاق وسائط',
                            ],
                            badgeCount: '1',
                            onTap: _openChat,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LuxuryPortalCard(
                            title: 'صلالة للمحاسبة',
                            subtitle: 'النظام المحاسبي الدولي\nIFRS / IAS',
                            icon: Icons.account_balance_rounded,
                            borderColor: _gold,
                            bgGradient: const [
                              Color(0xFF282012),
                              Color(0xFF14110C),
                            ],
                            features: const [
                              'معايير دولية',
                              'تقارير فورية',
                              'أمان مالي',
                            ],
                            onTap: _openAccounting,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF15130E),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _gold.withOpacity(0.45)),
                    ),
                    child: const Text(
                      'صلالة • معايير دولية وحماية وأمان متكامل',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _goldLight,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

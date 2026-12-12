import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/screens/portal/salalah_portal_screen.dart';
import 'package:salalahapp/services/supabase_storage_service.dart';

void main() {
  runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      ErrorWidget.builder = (FlutterErrorDetails details) {
        return Material(
          color: const Color(0xFF0A0A0C),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: SelectableText(
                  'خطأ في الواجهة:\n${details.exceptionAsString()}',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 13),
                ),
              ),
            ),
          ),
        );
      };

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        BootTestState.error.value =
            '${details.exceptionAsString()}\n${details.stack}';
      };

      try {
        await Firebase.initializeApp();
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      } catch (e, stack) {
        BootTestState.error.value = 'Firebase Init Error:\n$e\n$stack';
      }

      try {
        await SupabaseStorageService.initialize();
      } catch (e, stack) {
        debugPrint('Supabase Init Error:\n$e\n$stack');
      }

      runApp(const SalalahAccountingApp());
    },
    (error, stack) {
      BootTestState.error.value = '$error\n$stack';
    },
  );
}

class BootTestState {
  static final ValueNotifier<String?> error = ValueNotifier<String?>(null);
}

class SalalahAccountingApp extends StatelessWidget {
  const SalalahAccountingApp({super.key});

  static List<AccountNode> _defaultChartOfAccounts() {
    return const [
      AccountNode(
        id: 'acc-1101',
        code: '1101',
        name: 'الصندوق الرئيسي',
        type: AccountType.asset,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
      AccountNode(
        id: 'acc-1102',
        code: '1102',
        name: 'البنك والحسابات الجارية',
        type: AccountType.asset,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
      AccountNode(
        id: 'acc-1201',
        code: '1201',
        name: 'المخزون السلعي (IAS 2)',
        type: AccountType.asset,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
      AccountNode(
        id: 'acc-1202',
        code: '1202',
        name: 'العملاء والذمم المدينة',
        type: AccountType.asset,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
      AccountNode(
        id: 'acc-2101',
        code: '2101',
        name: 'الموردون والذمم الدائنة',
        type: AccountType.liability,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
      AccountNode(
        id: 'acc-3101',
        code: '3101',
        name: 'رأس المال وحقوق الملكية',
        type: AccountType.equity,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
      AccountNode(
        id: 'acc-4101',
        code: '4101',
        name: 'إيرادات المبيعات والخدمات',
        type: AccountType.revenue,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
      AccountNode(
        id: 'acc-5101',
        code: '5101',
        name: 'تكلفة البضاعة المباعة (COGS)',
        type: AccountType.expense,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
      AccountNode(
        id: 'acc-5201',
        code: '5201',
        name: 'المصروفات التشغيلية والإدارية',
        type: AccountType.expense,
        level: 3,
        isActive: true,
        allowsDirectPosting: true,
      ),
    ];
  }

  static const Map<AppCurrency, double> _defaultRatesToYer = {
    AppCurrency.yer: 1.0,
    AppCurrency.sar: 1.0,
    AppCurrency.usd: 1.0,
    AppCurrency.aed: 1.0,
    AppCurrency.eur: 1.0,
  };

  @override
  Widget build(BuildContext context) {
    final baseDark = ThemeData.dark();

    return MaterialApp(
      title: 'صلالة للمحاسبة والشات',
      debugShowCheckedModeBanner: false,
      theme: baseDark.copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0C),
        textTheme: GoogleFonts.cairoTextTheme(baseDark.textTheme),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD4AF37),
          secondary: Color(0xFF00A884),
          surface: Color(0xFF141820),
        ),
      ),
      home: ValueListenableBuilder<String?>(
        valueListenable: BootTestState.error,
        builder: (context, err, _) {
          if (err != null) {
            return Scaffold(
              backgroundColor: const Color(0xFF0A0A0C),
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      err,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                    ),
                  ),
                ),
              ),
            );
          }

          return StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: Color(0xFF0A0A0C),
                  body: Center(
                    child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
                  ),
                );
              }
              final user = snapshot.data;
              if (user == null) {
                return const SalalahAuthScreen();
              }
              return SalalahPortalScreen(
                user: user,
                defaultAccounts: _defaultChartOfAccounts(),
                defaultRatesToYer: _defaultRatesToYer,
              );
            },
          );
        },
      ),
    );
  }
}

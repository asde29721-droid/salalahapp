import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';
import 'package:salalahapp/screens/accounting/accounting_home_screen.dart';

void main() {
  runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      ErrorWidget.builder = (FlutterErrorDetails details) {
        return Material(
          color: const Color(0xFF0E141B),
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
      } catch (e, stack) {
        BootTestState.error.value = 'Firebase Init Error:\n$e\n$stack';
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
    return MaterialApp(
      title: 'صلالة هب - النظام المحاسبي الدولي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E141B),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFC89D3C),
          secondary: Color(0xFF4ADE80),
          surface: Color(0xFF151E28),
        ),
      ),
      home: ValueListenableBuilder<String?>(
        valueListenable: BootTestState.error,
        builder: (context, err, _) {
          if (err != null) {
            return Scaffold(
              backgroundColor: const Color(0xFF0E141B),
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

          final accountingService = AccountingService();
          final firestoreService = FirestoreAccountingService(
            engine: accountingService,
          );

          return AccountingHomeScreen(
            companyId: 'salalah-hub-main',
            companyName: 'صلالة هب للأعمال والتجارة',
            accountingService: accountingService,
            firestoreService: firestoreService,
            initialAccounts: _defaultChartOfAccounts(),
            initialExchangeRatesToYer: _defaultRatesToYer,
            currentRole: UserRole.owner,
            actorName: 'أبو سالم',
            actorId: 'owner-user',
          );
        },
      ),
    );
  }
}

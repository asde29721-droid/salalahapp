import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'firebase_options.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_screen.dart';

void main() {
  runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        CrashStore.setError('${details.exceptionAsString()}\n${details.stack}');
      };

      runApp(const SalalahApp());
    },
    (error, stack) {
      CrashStore.setError('$error\n$stack');
    },
  );
}

class CrashStore {
  static final ValueNotifier<String?> lastError = ValueNotifier<String?>(null);

  static void setError(String msg) {
    lastError.value ??= msg;
  }
}

class SalalahApp extends StatefulWidget {
  const SalalahApp({super.key});

  @override
  State<SalalahApp> createState() => _SalalahAppState();
}

class _SalalahAppState extends State<SalalahApp> {
  Future<void>? _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _initialize();
  }

  Future<void> _initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 12));
    } catch (e, stack) {
      CrashStore.setError('Firebase init error:\n$e\n\n$stack');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'صلالة للمحاسبة',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0C),
      ),
      home: ValueListenableBuilder<String?>(
        valueListenable: CrashStore.lastError,
        builder: (context, err, _) {
          if (err != null) {
            return CrashScreen(errorText: err);
          }
          return FutureBuilder<void>(
            future: _initFuture,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
                  ),
                );
              }
              return const AuthGate();
            },
          );
        },
      ),
    );
  }
}

class CrashScreen extends StatelessWidget {
  final String errorText;
  const CrashScreen({super.key, required this.errorText});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141418),
        title: const Text('سبب توقف التطبيق'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: SelectableText(
            errorText,
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: Colors.amber, fontSize: 13),
          ),
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
            ),
          );
        }
        if (snapshot.hasError) {
          return CrashScreen(errorText: 'Auth error:\n${snapshot.error}');
        }
        if (snapshot.hasData) return const HomeScreen();
        return const LoginScreen();
      },
    );
  }
}

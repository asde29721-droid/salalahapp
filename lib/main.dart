import 'dart:async';
import 'package:flutter/material.dart';

void main() {
  runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        BootTestState.error.value =
            '${details.exceptionAsString()}\n${details.stack}';
      };

      runApp(const SalalahIsolationTestApp());
    },
    (error, stack) {
      BootTestState.error.value = '$error\n$stack';
    },
  );
}

class BootTestState {
  static final ValueNotifier<String?> error = ValueNotifier<String?>(null);
}

class SalalahIsolationTestApp extends StatelessWidget {
  const SalalahIsolationTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'صلالة - فحص الإقلاع',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0C),
      ),
      home: ValueListenableBuilder<String?>(
        valueListenable: BootTestState.error,
        builder: (context, err, _) {
          if (err != null) {
            return Scaffold(
              backgroundColor: const Color(0xFF0A0A0C),
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: SelectableText(
                    err,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                  ),
                ),
              ),
            );
          }

          return const Scaffold(
            backgroundColor: Color(0xFF0A0A0C),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: Color(0xFFD4AF37), size: 64),
                  SizedBox(height: 16),
                  Text(
                    'SALALAH BOOT OK',
                    style: TextStyle(
                      color: Color(0xFFD4AF37),
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'الإقلاع الأساسي شغال بدون مشاكل',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

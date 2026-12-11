import 'package:flutter/material.dart';

class SalalahTheme {
  SalalahTheme._();

  static const Color bgDark = Color(0xFF0B141A);
  static const Color surfaceDark = Color(0xFF141F26);
  static const Color surfaceElevated = Color(0xFF1F2C34);
  static const Color myBubbleDark = Color(0xFF005C4B);
  static const Color otherBubbleDark = Color(0xFF1F2C34);

  static const Color waGreenBright = Color(0xFF25D366);
  static const Color waGreenDeep = Color(0xFF075E54);
  static const Color gold = Color(0xFFD4AF37);
  static const Color readBlue = Color(0xFF53BDEB);

  static const LinearGradient waGreenGradient = LinearGradient(
    colors: [waGreenBright, waGreenDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> get greenGlow => [
        BoxShadow(
          color: waGreenBright.withOpacity(0.35),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static BoxDecoration shadedCircleDecoration() {
    return BoxDecoration(
      shape: BoxShape.circle,
      gradient: waGreenGradient,
      border: Border.all(
        color: const Color(0xFF69F0AE).withOpacity(0.55),
        width: 1,
      ),
      boxShadow: greenGlow,
    );
  }

  static BoxDecoration shadedRoundedDecoration({double radius = 11}) {
    return BoxDecoration(
      gradient: waGreenGradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white24, width: 0.8),
      boxShadow: [
        BoxShadow(
          color: waGreenBright.withOpacity(0.28),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  static BoxDecoration attachmentCircleDecoration(Color start, Color end) {
    return BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        colors: [start, end],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      border: Border.all(color: Colors.white24, width: 0.9),
      boxShadow: [
        BoxShadow(
          color: start.withOpacity(0.38),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}

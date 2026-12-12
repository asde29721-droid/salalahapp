import 'dart:math' as math;
import 'package:flutter/material.dart';

class PortalColors {
  const PortalColors._();

  static const Color bgDark = Color(0xFF0A0C10);
  static const Color headerBg = Color(0xFF10131A);
  static const Color cardDark = Color(0xFF151922);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFEBD07A);
  static const Color goldDark = Color(0xFFB38B24);
  static const Color emeraldAccent = Color(0xFF25D366);
  static const Color emeraldCardStart = Color(0xFF103C2E);
  static const Color emeraldCardEnd = Color(0xFF091B16);
  static const Color goldCardStart = Color(0xFF342712);
  static const Color goldCardEnd = Color(0xFF15110A);
}

/// رسّام الزخرفة الهندسية الإسلامية الخفيفة في الخلفية والبطاقات
class IslamicPatternPainter extends CustomPainter {
  final Color color;
  final double spacing;

  const IslamicPatternPainter({
    this.color = const Color(0x18D4AF37),
    this.spacing = 46,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75;

    final double half = spacing / 2;
    for (double y = -spacing; y < size.height + spacing; y += spacing) {
      for (double x = -spacing; x < size.width + spacing; x += spacing) {
        _drawOctagram(canvas, Offset(x + half, y + half), spacing * 0.36, paint);
      }
    }
  }

  void _drawOctagram(Canvas canvas, Offset center, double radius, Paint paint) {
    final Path square1 = Path();
    final Path square2 = Path();

    for (int i = 0; i < 4; i++) {
      final double a1 = (math.pi / 4) + (i * math.pi / 2);
      final double a2 = i * math.pi / 2;

      final Offset p1 = Offset(
        center.dx + radius * math.cos(a1),
        center.dy + radius * math.sin(a1),
      );
      final Offset p2 = Offset(
        center.dx + radius * math.cos(a2),
        center.dy + radius * math.sin(a2),
      );

      if (i == 0) {
        square1.moveTo(p1.dx, p1.dy);
        square2.moveTo(p2.dx, p2.dy);
      } else {
        square1.lineTo(p1.dx, p1.dy);
        square2.lineTo(p2.dx, p2.dy);
      }
    }
    square1.close();
    square2.close();

    canvas.drawPath(square1, paint);
    canvas.drawPath(square2, paint);
  }

  @override
  bool shouldRepaint(covariant IslamicPatternPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.spacing != spacing;
  }
}

/// عنوان القسم مع الزخرفة الماسية والخط الذهبي المتدرج
class PortalSectionHeader extends StatelessWidget {
  final String title;

  const PortalSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 8),
        const Icon(
          Icons.diamond_outlined,
          color: PortalColors.gold,
          size: 13,
        ),
        const SizedBox(width: 2),
        Icon(
          Icons.diamond_outlined,
          color: PortalColors.gold.withOpacity(0.65),
          size: 11,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 1.2,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  PortalColors.gold.withOpacity(0.75),
                  PortalColors.gold.withOpacity(0.15),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// بطاقة البوابة الرئيسية (صلالة للشات / صلالة للمحاسبة)
class PortalGatewayCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final IconData icon;
  final Color iconColor;
  final Color glowColor;
  final Color patternColor;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final bool isLoading;

  const PortalGatewayCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.icon,
    required this.iconColor,
    required this.glowColor,
    required this.patternColor,
    required this.gradientColors,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: PortalColors.gold.withOpacity(0.72),
          width: 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor.withOpacity(0.24),
            blurRadius: 18,
            spreadRadius: 1,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isLoading ? null : onTap,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: gradientColors,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: IslamicPatternPainter(
                      color: patternColor,
                      spacing: 42,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: iconColor.withOpacity(0.14),
                          border: Border.all(
                            color: iconColor.withOpacity(0.45),
                            width: 1.1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: iconColor.withOpacity(0.22),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: Icon(icon, color: iconColor, size: 28),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              PortalColors.goldLight,
                              PortalColors.goldDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: PortalColors.gold.withOpacity(0.28),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: isLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: PortalColors.bgDark,
                                  ),
                                )
                              : Text(
                                  buttonLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: PortalColors.bgDark,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// بطاقة الخدمات الثقافية والإيمانية (الأقسام الأربعة)
class PortalServiceTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback onTap;

  const PortalServiceTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PortalColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: PortalColors.gold.withOpacity(0.24),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: PortalColors.goldLight, size: 30),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                if (actionLabel != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: PortalColors.gold.withOpacity(0.14),
                      border: Border(
                        top: BorderSide(
                          color: PortalColors.gold.withOpacity(0.22),
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.play_arrow_rounded,
                          color: PortalColors.goldLight,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          actionLabel!,
                          style: const TextStyle(
                            color: PortalColors.goldLight,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// بطاقة الخدمات الإضافية أسفل الواجهة (أسعار الصرف، توقيت العالم، إضافة خدمة)
class PortalExtraTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isPlaceholder;
  final VoidCallback onTap;

  const PortalExtraTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.isPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: isPlaceholder
            ? const Color(0xFF101319)
            : PortalColors.cardDark,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: isPlaceholder
                    ? Colors.white24
                    : PortalColors.gold.withOpacity(0.32),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: isPlaceholder ? Colors.white54 : PortalColors.goldLight,
                  size: 20,
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isPlaceholder ? Colors.white70 : Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

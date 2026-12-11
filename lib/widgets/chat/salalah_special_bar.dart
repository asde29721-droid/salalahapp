import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/theme/salalah_theme.dart';
import '../../screens/ads/salalah_ads_screen.dart';
import '../../screens/news/news_screen.dart';

class SalalahSpecialBar extends StatelessWidget {
  static const String _facebookUrl =
      'https://www.facebook.com/share/1AMaQVxWKz/';
  static const String _developerWhatsappUrl =
      'https://wa.me/601169121455?text=%D9%85%D8%B1%D8%AD%D8%A8%D8%A7%D9%8B%20%D8%A3%D8%A8%D9%88%20%D8%B3%D8%A7%D9%84%D9%85%D8%8C%20%D8%A3%D8%AA%D9%88%D8%A7%D8%B5%D9%84%20%D9%85%D8%B9%D9%83%20%D8%B9%D8%A8%D8%B1%20%D8%B5%D9%84%D8%A7%D9%84%D8%A9%20%D8%B4%D8%A7%D8%AA';

  final bool isYoutubeOpen;
  final VoidCallback onToggleYoutube;

  const SalalahSpecialBar({
    super.key,
    required this.isYoutubeOpen,
    required this.onToggleYoutube,
  });

  Future<void> _launchExternal(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يمكن فتح الرابط حالياً')),
      );
    }
  }

  Widget _chip({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? color.withOpacity(0.25) : SalalahTheme.surfaceDark,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active ? color : color.withOpacity(0.4),
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      color: SalalahTheme.bgDark,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _chip(
            icon: Icons.public,
            label: 'الأخبار',
            color: SalalahTheme.waGreenBright,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NewsScreen()),
            ),
          ),
          const SizedBox(width: 6),
          _chip(
            icon: Icons.play_circle_fill,
            label: 'يوتيوب',
            color: const Color(0xFFE53935),
            active: isYoutubeOpen,
            onTap: onToggleYoutube,
          ),
          const SizedBox(width: 6),
          _chip(
            icon: Icons.campaign_rounded,
            label: 'إعلانات صلالة',
            color: SalalahTheme.gold,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SalalahAdsScreen()),
            ),
          ),
          const SizedBox(width: 6),
          _chip(
            icon: Icons.facebook,
            label: 'فيسبوك',
            color: const Color(0xFF1877F2),
            onTap: () => _launchExternal(context, _facebookUrl),
          ),
          const SizedBox(width: 6),
          _chip(
            icon: Icons.support_agent_rounded,
            label: 'المطور',
            color: SalalahTheme.waGreenBright,
            onTap: () => _launchExternal(context, _developerWhatsappUrl),
          ),
        ],
      ),
    );
  }
}

class SalalahYoutubePanel extends StatelessWidget {
  final WebViewController controller;
  final VoidCallback onClose;

  const SalalahYoutubePanel({
    super.key,
    required this.controller,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 260,
      color: Colors.black,
      child: Column(
        children: [
          SizedBox(
            height: 36,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 19),
                  onPressed: onClose,
                ),
                IconButton(
                  icon:
                      const Icon(Icons.refresh, color: Colors.white, size: 19),
                  onPressed: controller.reload,
                ),
              ],
            ),
          ),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: WebViewWidget(controller: controller),
            ),
          ),
        ],
      ),
    );
  }
}

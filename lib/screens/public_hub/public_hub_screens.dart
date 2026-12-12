import 'package:flutter/material.dart';
import 'public_hub_data.dart';
import 'public_hub_models.dart';

class PublicHubTopBar extends StatelessWidget {
  const PublicHubTopBar({super.key});

  static const Color _gold = Color(0xFFD4AF37);
  static const Color _cardBg = Color(0xFF141820);

  Widget _tile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _gold.withOpacity(0.45), width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: _gold, size: 22),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white54, fontSize: 9.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'الواحة الروحية والإذاعية',
          style: TextStyle(
            color: _gold,
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _tile(
              context: context,
              icon: Icons.menu_book_rounded,
              title: 'قنوات القرآن',
              subtitle: '20 إذاعة',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PublicAudioChannelsScreen(
                    title: 'قنوات القرآن الكريم',
                    channels: PublicHubData.quranChannels,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _tile(
              context: context,
              icon: Icons.volunteer_activism_rounded,
              title: 'أذكار وأدعية',
              subtitle: '20 ذكراً',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PublicAdhkarScreen()),
              ),
            ),
            const SizedBox(width: 6),
            _tile(
              context: context,
              icon: Icons.mosque_rounded,
              title: 'أحاديث ومواعظ',
              subtitle: '20 قناة',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PublicAudioChannelsScreen(
                    title: 'أحاديث ومواعظ',
                    channels: PublicHubData.sermonsChannels,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _tile(
              context: context,
              icon: Icons.radio_rounded,
              title: 'راديو العالم',
              subtitle: '20 إذاعة',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PublicAudioChannelsScreen(
                    title: 'راديو العالم',
                    channels: PublicHubData.worldRadioChannels,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class PublicAudioChannelsScreen extends StatefulWidget {
  final String title;
  final List<PublicMediaChannel> channels;

  const PublicAudioChannelsScreen({
    super.key,
    required this.title,
    required this.channels,
  });

  @override
  State<PublicAudioChannelsScreen> createState() =>
      _PublicAudioChannelsScreenState();
}

class _PublicAudioChannelsScreenState extends State<PublicAudioChannelsScreen> {
  final FallbackAudioController _audio = FallbackAudioController();

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        appBar: AppBar(
          backgroundColor: const Color(0xFF141820),
          title: Text(
            widget.title,
            style: const TextStyle(
              color: Color(0xFFD4AF37),
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          actions: [
            if (_audio.isPlaying || _audio.isLoading)
              IconButton(
                tooltip: 'إيقاف البث',
                icon: const Icon(Icons.stop_circle_outlined, color: Colors.redAccent),
                onPressed: () => _audio.stop(
                  onStateChanged: () {
                    if (mounted) setState(() {});
                  },
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            if (_audio.statusMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                color: const Color(0xFF1A222C),
                child: Text(
                  _audio.statusMessage!,
                  style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 12.5),
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: widget.channels.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final ch = widget.channels[index];
                  final isCurrent = _audio.currentChannelId == ch.id;
                  final isPlayingThis = isCurrent && _audio.isPlaying;
                  final isLoadingThis = isCurrent && _audio.isLoading;

                  return Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF141820),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isCurrent
                            ? const Color(0xFFD4AF37)
                            : Colors.white12,
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isCurrent
                            ? const Color(0xFFD4AF37)
                            : const Color(0xFF1F2733),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: isCurrent
                                ? const Color(0xFF0A0A0C)
                                : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      title: Text(
                        ch.title,
                        textDirection:
                            ch.isArabic ? TextDirection.rtl : TextDirection.ltr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        ch.subtitle,
                        textDirection:
                            ch.isArabic ? TextDirection.rtl : TextDirection.ltr,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                      trailing: isLoadingThis
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFD4AF37),
                              ),
                            )
                          : Icon(
                              isPlayingThis
                                  ? Icons.stop_circle_rounded
                                  : Icons.play_circle_fill_rounded,
                              color: isPlayingThis
                                  ? Colors.redAccent
                                  : const Color(0xFF25D366),
                              size: 32,
                            ),
                      onTap: () => _audio.playChannel(
                        ch,
                        onStateChanged: () {
                          if (mounted) setState(() {});
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PublicAdhkarScreen extends StatelessWidget {
  const PublicAdhkarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const items = PublicHubData.adhkarItems;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        appBar: AppBar(
          backgroundColor: const Color(0xFF141820),
          title: const Text(
            'أذكار وأدعية (بدون إنترنت)',
            style: TextStyle(
              color: Color(0xFFD4AF37),
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
        ),
        body: ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = items[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF141820),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFD4AF37).withOpacity(0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: item.isArabic
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${index + 1}. ${item.title}',
                          textDirection: item.isArabic
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          style: const TextStyle(
                            color: Color(0xFFD4AF37),
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          item.category,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.text,
                    textDirection:
                        item.isArabic ? TextDirection.rtl : TextDirection.ltr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.note,
                    textDirection:
                        item.isArabic ? TextDirection.rtl : TextDirection.ltr,
                    style: const TextStyle(
                      color: Color(0xFF25D366),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

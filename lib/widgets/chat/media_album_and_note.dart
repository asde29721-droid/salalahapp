import 'dart:convert';
import 'package:flutter/material.dart';
import 'video_message_player.dart';

class MediaAlbumGrid extends StatelessWidget {
  final String mediaUrlJson;
  final String caption;

  const MediaAlbumGrid({
    super.key,
    required this.mediaUrlJson,
    required this.caption,
  });

  List<String> _parseUrls() {
    try {
      final decoded = jsonDecode(mediaUrlJson);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().trim())
            .where((u) => u.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    final trimmed = mediaUrlJson.trim();
    return trimmed.isEmpty ? const <String>[] : <String>[trimmed];
  }

  void _openViewer(BuildContext context, List<String> urls, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _FullAlbumViewer(
          urls: urls,
          initialIndex: initialIndex,
          caption: caption,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final urls = _parseUrls();
    if (urls.isEmpty) {
      return const Text(
        'تعذر عرض الألبوم',
        style: TextStyle(color: Colors.white54),
      );
    }

    final displayCount = urls.length > 4 ? 4 : urls.length;
    final extraCount = urls.length - 4;

    return SizedBox(
      width: 225,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: displayCount,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 3,
          mainAxisSpacing: 3,
        ),
        itemBuilder: (context, index) {
          final isLastWithMore = index == 3 && extraCount > 0;
          return GestureDetector(
            onTap: () => _openViewer(context, urls, index),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    urls[index],
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.black26,
                      child: const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                  if (isLastWithMore)
                    Container(
                      color: Colors.black54,
                      alignment: Alignment.center,
                      child: Text(
                        '+$extraCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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

class _FullAlbumViewer extends StatefulWidget {
  final List<String> urls;
  final int initialIndex;
  final String caption;

  const _FullAlbumViewer({
    required this.urls,
    required this.initialIndex,
    required this.caption,
  });

  @override
  State<_FullAlbumViewer> createState() => _FullAlbumViewerState();
}

class _FullAlbumViewerState extends State<_FullAlbumViewer> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(
            'صورة ${_currentIndex + 1} من ${widget.urls.length}',
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.urls.length,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemBuilder: (context, index) => InteractiveViewer(
                  child: Center(
                    child: Image.network(widget.urls[index], fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            if (widget.caption.isNotEmpty)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    widget.caption,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class VideoNoteBubble extends StatelessWidget {
  final String videoUrl;

  const VideoNoteBubble({super.key, required this.videoUrl});

  static const Color _waGreenBright = Color(0xFF25D366);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => FullScreenVideoScreen(
              videoUrl: videoUrl,
              caption: 'رسالة مرئية',
            ),
          ),
        );
      },
      child: Container(
        width: 195,
        height: 195,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFF0E2930), Color(0xFF1A434E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: _waGreenBright, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: _waGreenBright.withOpacity(0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black54,
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
            Positioned(
              bottom: 18,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.videocam_rounded,
                      color: _waGreenBright,
                      size: 14,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'رسالة مرئية',
                      style: TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

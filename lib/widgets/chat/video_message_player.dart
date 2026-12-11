import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoMessageCard extends StatelessWidget {
  final String videoUrl;
  final bool isHd;
  final String caption;

  const VideoMessageCard({
    super.key,
    required this.videoUrl,
    required this.isHd,
    required this.caption,
  });

  static const Color _waGreenBright = Color(0xFF25D366);
  static const Color _gold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => FullScreenVideoScreen(
              videoUrl: videoUrl,
              caption: caption,
            ),
          ),
        );
      },
      child: Container(
        width: 225,
        height: 155,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            colors: [Color(0xFF102027), Color(0xFF1C313A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.white12),
        ),
        child: Stack(
          children: [
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black54,
                  border: Border.all(color: _waGreenBright, width: 1.5),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
            if (isHd)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: _gold, width: 1),
                  ),
                  child: const Text(
                    'HD',
                    style: TextStyle(
                      color: _gold,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            const Positioned(
              bottom: 8,
              right: 10,
              child: Row(
                children: [
                  Icon(Icons.videocam_rounded, color: Colors.white70, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'فيديو',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FullScreenVideoScreen extends StatefulWidget {
  final String videoUrl;
  final String caption;

  const FullScreenVideoScreen({
    super.key,
    required this.videoUrl,
    required this.caption,
  });

  @override
  State<FullScreenVideoScreen> createState() => _FullScreenVideoScreenState();
}

class _FullScreenVideoScreenState extends State<FullScreenVideoScreen> {
  static const Color _waGreenBright = Color(0xFF25D366);

  late final VideoPlayerController _controller;
  bool _isReady = false;
  bool _hasError = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      await _controller.initialize();
      await _controller.play();
      if (mounted) {
        setState(() => _isReady = true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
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
          title: const Text(
            'فيديو',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          actions: [
            if (_isReady)
              IconButton(
                icon: Icon(
                  _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: Colors.white,
                ),
                onPressed: () {
                  final next = !_isMuted;
                  _controller.setVolume(next ? 0.0 : 1.0);
                  setState(() => _isMuted = next);
                },
              ),
          ],
        ),
        body: _hasError
            ? const Center(
                child: Text(
                  'تعذر تشغيل الفيديو حالياً',
                  style: TextStyle(color: Colors.white70),
                ),
              )
            : !_isReady
                ? const Center(
                    child: CircularProgressIndicator(color: _waGreenBright),
                  )
                : ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) {
                      final totalMs = value.duration.inMilliseconds > 0
                          ? value.duration.inMilliseconds.toDouble()
                          : 1.0;
                      final posMs = value.position.inMilliseconds
                          .clamp(0, totalMs.toInt())
                          .toDouble();

                      return Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: GestureDetector(
                                onTap: () {
                                  if (value.isPlaying) {
                                    _controller.pause();
                                  } else {
                                    _controller.play();
                                  }
                                },
                                child: AspectRatio(
                                  aspectRatio: value.aspectRatio > 0
                                      ? value.aspectRatio
                                      : 16 / 9,
                                  child: VideoPlayer(_controller),
                                ),
                              ),
                            ),
                          ),
                          SafeArea(
                            top: false,
                            child: Container(
                              color: Colors.black87,
                              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (widget.caption.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        widget.caption,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                          value.isPlaying
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          color: _waGreenBright,
                                          size: 28,
                                        ),
                                        onPressed: () {
                                          if (value.isPlaying) {
                                            _controller.pause();
                                          } else {
                                            _controller.play();
                                          }
                                        },
                                      ),
                                      Text(
                                        _format(value.position),
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Expanded(
                                        child: Slider(
                                          min: 0,
                                          max: totalMs,
                                          value: posMs,
                                          activeColor: _waGreenBright,
                                          inactiveColor: Colors.white24,
                                          onChanged: (v) {
                                            _controller.seekTo(
                                              Duration(milliseconds: v.round()),
                                            );
                                          },
                                        ),
                                      ),
                                      Text(
                                        _format(value.duration),
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import '../models/live_tv_channel.dart';

class NativeLivePlayerScreen extends StatefulWidget {
  final LiveTvChannel channel;

  const NativeLivePlayerScreen({
    super.key,
    required this.channel,
  });

  @override
  State<NativeLivePlayerScreen> createState() => _NativeLivePlayerScreenState();
}

class _NativeLivePlayerScreenState extends State<NativeLivePlayerScreen> {
  static const Color _bgDark = Color(0xFF0A0E17);
  static const Color _cardDark = Color(0xFF131A29);
  static const Color _gold = Color(0xFFD4AF37);

  VideoPlayerController? _controller;
  int _urlIndex = 0;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isMuted = false;
  bool _isFullScreen = false;

  @override
  void initState() {
    super.initState();
    _initStream(0);
  }

  Future<void> _initStream(int index) async {
    if (index >= widget.channel.streamUrls.length) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _urlIndex = index;
        _isLoading = true;
        _hasError = false;
      });
    }

    final VideoPlayerController? oldController = _controller;
    _controller = null;
    await oldController?.dispose();

    final Uri uri = Uri.parse(widget.channel.streamUrls[index]);
    final VideoPlayerController nextController =
        VideoPlayerController.networkUrl(uri);

    try {
      await nextController.initialize();
      await nextController.setVolume(_isMuted ? 0.0 : 1.0);
      await nextController.play();

      if (!mounted) {
        await nextController.dispose();
        return;
      }

      setState(() {
        _controller = nextController;
        _isLoading = false;
        _hasError = false;
      });
    } catch (_) {
      await nextController.dispose();
      if (mounted) {
        _initStream(index + 1);
      }
    }
  }

  void _togglePlayPause() {
    final VideoPlayerController? ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    setState(() {
      if (ctrl.value.isPlaying) {
        ctrl.pause();
      } else {
        ctrl.play();
      }
    });
  }

  void _toggleMute() {
    final VideoPlayerController? ctrl = _controller;
    setState(() {
      _isMuted = !_isMuted;
      ctrl?.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  Future<void> _toggleFullScreen() async {
    setState(() => _isFullScreen = !_isFullScreen);
    if (_isFullScreen) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await _restorePortrait();
    }
  }

  Future<void> _restorePortrait() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
    ]);
  }

  @override
  void dispose() {
    _restorePortrait();
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildVideoArea() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircularProgressIndicator(color: _gold),
            SizedBox(height: 12),
            Text(
              'جاري الاتصال بالبث المباشر...',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (_hasError || _controller == null || !_controller!.value.isInitialized) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.wifi_off_rounded, color: _gold, size: 42),
            const SizedBox(height: 10),
            Text(
              'تعذر تشغيل البث حالياً، يرجى المحاولة مرة أخرى',
              style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: _bgDark,
              ),
              onPressed: () => _initStream(0),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                'إعادة المحاولة',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }

    return Center(
      child: AspectRatio(
        aspectRatio: _controller!.value.aspectRatio > 0
            ? _controller!.value.aspectRatio
            : 16 / 9,
        child: VideoPlayer(_controller!),
      ),
    );
  }

  Widget _buildControlsBar() {
    final bool isPlaying = _controller?.value.isPlaying ?? false;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withAlpha(60)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.circle, color: Colors.white, size: 7),
                const SizedBox(width: 4),
                Text(
                  'مباشر',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
            icon: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: _gold,
            ),
            onPressed: _togglePlayPause,
          ),
          IconButton(
            tooltip: _isMuted ? 'تفعيل الصوت' : 'كتم الصوت',
            icon: Icon(
              _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: Colors.white,
            ),
            onPressed: _toggleMute,
          ),
          IconButton(
            tooltip: 'تحديث البث',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () => _initStream(_urlIndex),
          ),
          IconButton(
            tooltip: _isFullScreen ? 'تصغير الشاشة' : 'ملء الشاشة',
            icon: Icon(
              _isFullScreen
                  ? Icons.fullscreen_exit_rounded
                  : Icons.fullscreen_rounded,
              color: _gold,
            ),
            onPressed: _toggleFullScreen,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: _isFullScreen
            ? null
            : AppBar(
                backgroundColor: _cardDark,
                elevation: 0,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.channel.nameAr,
                      style: GoogleFonts.cairo(
                        color: _gold,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.channel.subtitleAr,
                      style: GoogleFonts.cairo(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: Colors.black,
                  child: _buildVideoArea(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: _buildControlsBar(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

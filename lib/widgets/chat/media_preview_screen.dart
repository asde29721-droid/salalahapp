import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../services/supabase_storage_service.dart';
import 'image_editor_screen.dart';

class MediaPreviewResult {
  final File file;
  final String caption;
  final bool isHd;

  const MediaPreviewResult({
    required this.file,
    required this.caption,
    required this.isHd,
  });
}

class MediaPreviewScreen extends StatefulWidget {
  final File file;
  final bool isVideo;
  final String receiverEmail;

  const MediaPreviewScreen({
    super.key,
    required this.file,
    required this.isVideo,
    required this.receiverEmail,
  });

  @override
  State<MediaPreviewScreen> createState() => _MediaPreviewScreenState();
}

class _MediaPreviewScreenState extends State<MediaPreviewScreen> {
  static const Color _surfaceDark = Color(0xFF1F2C34);
  static const Color _waGreenBright = Color(0xFF25D366);
  static const Color _waGreenDeep = Color(0xFF075E54);
  static const Color _gold = Color(0xFFD4AF37);

  final TextEditingController _captionController = TextEditingController();
  late File _currentFile;
  VideoPlayerController? _videoController;
  bool _isHd = false;
  bool _videoReady = false;
  String _sizeLabel = '';

  @override
  void initState() {
    super.initState();
    _currentFile = widget.file;
    _loadFileInfo();
    if (widget.isVideo) {
      _initVideo();
    }
  }

  Future<void> _loadFileInfo() async {
    final size = await _currentFile.length();
    if (mounted) {
      setState(() => _sizeLabel = SupabaseStorageService.formatFileSize(size));
    }
  }

  Future<void> _initVideo() async {
    final controller = VideoPlayerController.file(_currentFile);
    _videoController = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      if (mounted) setState(() => _videoReady = true);
    } catch (_) {
      if (mounted) setState(() => _videoReady = false);
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _openEditor() async {
    final edited = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (_) => ImageEditorScreen(file: _currentFile)),
    );
    if (edited != null && mounted) {
      setState(() => _currentFile = edited);
      _loadFileInfo();
    }
  }

  void _toggleHd() {
    setState(() => _isHd = !_isHd);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text(
          _isHd
              ? 'تم تعيين الجودة العالية (HD)'
              : 'تم تعيين الجودة القياسية',
        ),
      ),
    );
  }

  void _confirmSend() {
    Navigator.pop(
      context,
      MediaPreviewResult(
        file: _currentFile,
        caption: _captionController.text.trim(),
        isHd: _isHd,
      ),
    );
  }

  Widget _buildPreviewContent() {
    if (!widget.isVideo) {
      return InteractiveViewer(
        child: Image.file(_currentFile, fit: BoxFit.contain),
      );
    }

    final controller = _videoController;
    if (!_videoReady || controller == null) {
      return const CircularProgressIndicator(color: _waGreenBright);
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return GestureDetector(
          onTap: () {
            if (value.isPlaying) {
              controller.pause();
            } else {
              controller.play();
            }
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              AspectRatio(
                aspectRatio:
                    value.aspectRatio > 0 ? value.aspectRatio : 16 / 9,
                child: VideoPlayer(controller),
              ),
              if (!value.isPlaying)
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black54,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
            ],
          ),
        );
      },
    );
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
          title: _sizeLabel.isEmpty
              ? const SizedBox.shrink()
              : Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _sizeLabel,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
          actions: [
            if (!widget.isVideo)
              IconButton(
                icon: const Icon(Icons.edit_rounded, color: Colors.white),
                tooltip: 'تعديل',
                onPressed: _openEditor,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: InkWell(
                onTap: _toggleHd,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _isHd ? _gold.withOpacity(0.22) : Colors.white10,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _isHd ? _gold : Colors.white54,
                      width: 1.3,
                    ),
                  ),
                  child: Text(
                    'HD',
                    style: TextStyle(
                      color: _isHd ? _gold : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(child: Center(child: _buildPreviewContent())),
            SafeArea(
              top: false,
              child: Container(
                color: Colors.black87,
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: _surfaceDark,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: TextField(
                              controller: _captionController,
                              maxLines: 3,
                              minLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'إضافة شرح...',
                                hintStyle: TextStyle(color: Colors.white54),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: _confirmSend,
                          borderRadius: BorderRadius.circular(26),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [_waGreenBright, _waGreenDeep],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.receiverEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11.5,
                      ),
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

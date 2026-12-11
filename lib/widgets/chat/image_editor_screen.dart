import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';

class _DrawStroke {
  final List<Offset> points;
  final Color color;
  final double width;

  _DrawStroke({
    required this.points,
    required this.color,
    this.width = 4.0,
  });
}

class _EditorPainter extends CustomPainter {
  final List<_DrawStroke> strokes;

  const _EditorPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, stroke.width / 2, paint);
      } else {
        for (var i = 0; i < stroke.points.length - 1; i++) {
          canvas.drawLine(stroke.points[i], stroke.points[i + 1], paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EditorPainter oldDelegate) => true;
}

class ImageEditorScreen extends StatefulWidget {
  final File file;

  const ImageEditorScreen({super.key, required this.file});

  @override
  State<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends State<ImageEditorScreen> {
  static const Color _waGreenBright = Color(0xFF25D366);
  static const List<Color> _palette = [
    Colors.redAccent,
    Colors.amber,
    Color(0xFF25D366),
    Colors.lightBlueAccent,
    Colors.white,
    Colors.black,
  ];

  final GlobalKey _canvasKey = GlobalKey();
  final List<_DrawStroke> _strokes = <_DrawStroke>[];

  Color _selectedColor = Colors.redAccent;
  int _quarterTurns = 0;
  String _overlayText = '';
  Offset _textOffset = const Offset(48, 48);
  bool _isSaving = false;

  Future<void> _promptTextOverlay() async {
    final controller = TextEditingController(text: _overlayText);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF141F26),
          title: const Text(
            'إضافة نص على الصورة',
            style: TextStyle(color: Colors.white),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'اكتب النص هنا...',
              hintStyle: TextStyle(color: Colors.white54),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text(
                'تم',
                style: TextStyle(color: _waGreenBright),
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result != null && mounted) {
      setState(() => _overlayText = result);
    }
  }

  Future<void> _saveEditedImage() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final renderObj = _canvasKey.currentContext?.findRenderObject();
      if (renderObj is! RenderRepaintBoundary) {
        if (mounted) Navigator.pop(context, widget.file);
        return;
      }

      final ui.Image image = await renderObj.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        if (mounted) Navigator.pop(context, widget.file);
        return;
      }

      final dir = await getTemporaryDirectory();
      final outFile = File(
        '${dir.path}/salalah_edited_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await outFile.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      if (mounted) Navigator.pop(context, outFile);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حفظ التعديلات، حاول مجدداً')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
            'تعديل الصورة',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.undo_rounded, color: Colors.white),
              tooltip: 'تراجع',
              onPressed: _strokes.isEmpty
                  ? null
                  : () => setState(() => _strokes.removeLast()),
            ),
            IconButton(
              icon: const Icon(Icons.rotate_right_rounded, color: Colors.white),
              tooltip: 'تدوير',
              onPressed: () =>
                  setState(() => _quarterTurns = (_quarterTurns + 1) % 4),
            ),
            IconButton(
              icon: const Icon(Icons.title_rounded, color: Colors.white),
              tooltip: 'نص',
              onPressed: _promptTextOverlay,
            ),
            TextButton(
              onPressed: _isSaving ? null : _saveEditedImage,
              child: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _waGreenBright,
                      ),
                    )
                  : const Text(
                      'تم',
                      style: TextStyle(
                        color: _waGreenBright,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: RepaintBoundary(
                key: _canvasKey,
                child: Container(
                  color: Colors.black,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: RotatedBox(
                          quarterTurns: _quarterTurns,
                          child: Image.file(widget.file, fit: BoxFit.contain),
                        ),
                      ),
                      GestureDetector(
                        onPanStart: (details) {
                          setState(() {
                            _strokes.add(
                              _DrawStroke(
                                points: <Offset>[details.localPosition],
                                color: _selectedColor,
                              ),
                            );
                          });
                        },
                        onPanUpdate: (details) {
                          if (_strokes.isEmpty) return;
                          setState(() {
                            _strokes.last.points.add(details.localPosition);
                          });
                        },
                        child: CustomPaint(
                          painter: _EditorPainter(_strokes),
                          size: Size.infinite,
                        ),
                      ),
                      if (_overlayText.isNotEmpty)
                        Positioned(
                          left: _textOffset.dx,
                          top: _textOffset.dy,
                          child: GestureDetector(
                            onPanUpdate: (details) {
                              setState(() => _textOffset += details.delta);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _selectedColor.withOpacity(0.8),
                                ),
                              ),
                              child: Text(
                                _overlayText,
                                style: TextStyle(
                                  color: _selectedColor,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                color: const Color(0xFF141F26),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: _palette.map((color) {
                    final selected = _selectedColor == color;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedColor = color),
                      child: Container(
                        width: selected ? 34 : 28,
                        height: selected ? 34 : 28,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? _waGreenBright : Colors.white38,
                            width: selected ? 3 : 1.5,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

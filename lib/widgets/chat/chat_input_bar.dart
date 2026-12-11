import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../services/voice_recorder_service.dart';

class ChatInputBar extends StatefulWidget {
  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onAttachTap;
  final VoidCallback onCameraTap;
  final VoidCallback onMicTap;
  final VoidCallback? onVideoNoteTap;
  final bool isRecording;
  final bool isRecordingPaused;
  final Duration recordingDuration;
  final VoidCallback? onCancelRecording;
  final VoidCallback? onTogglePauseRecording;
  final VoidCallback? onSendRecording;

  const ChatInputBar({
    super.key,
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.onAttachTap,
    required this.onCameraTap,
    required this.onMicTap,
    this.onVideoNoteTap,
    this.isRecording = false,
    this.isRecordingPaused = false,
    this.recordingDuration = Duration.zero,
    this.onCancelRecording,
    this.onTogglePauseRecording,
    this.onSendRecording,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  bool _isVideoNoteMode = false;

  void _toggleMediaMode() {
    if (widget.onVideoNoteTap == null) return;
    setState(() => _isVideoNoteMode = !_isVideoNoteMode);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text(
          _isVideoNoteMode
              ? 'وضع الرسالة المرئية (اضغط للتسجيل، اضغط مطولاً للعودة للصوت)'
              : 'وضع الرسالة الصوتية (اضغط مطولاً للتبديل إلى رسالة مرئية)',
        ),
      ),
    );
  }

  Widget _buildRecordingBar() {
    final durationText =
        VoiceRecorderService.formatDuration(widget.recordingDuration);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: SalalahTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: SalalahTheme.waGreenBright.withOpacity(0.45),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                      ),
                      tooltip: 'حذف التسجيل',
                      onPressed:
                          widget.isSending ? null : widget.onCancelRecording,
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.fiber_manual_record_rounded,
                      color: widget.isRecordingPaused
                          ? Colors.amber
                          : Colors.redAccent,
                      size: 13,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      durationText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      widget.isRecordingPaused
                          ? 'متوقف مؤقتاً'
                          : 'جارٍ التسجيل...',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: Icon(
                        widget.isRecordingPaused
                            ? Icons.mic_rounded
                            : Icons.pause_rounded,
                        color: SalalahTheme.waGreenBright,
                      ),
                      tooltip:
                          widget.isRecordingPaused ? 'استئناف' : 'إيقاف مؤقت',
                      onPressed: widget.isSending
                          ? null
                          : widget.onTogglePauseRecording,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: widget.isSending ? null : widget.onSendRecording,
              borderRadius: BorderRadius.circular(26),
              child: Container(
                width: 48,
                height: 48,
                decoration: SalalahTheme.shadedCircleDecoration(),
                child: widget.isSending
                    ? const Padding(
                        padding: EdgeInsets.all(13),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isRecording) return _buildRecordingBar();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: SalalahTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.emoji_emotions_outlined,
                        color: Colors.white60,
                      ),
                      tooltip: 'الرموز التعبيرية',
                      onPressed: () {
                        widget.controller.text = '${widget.controller.text}😊';
                        widget.controller.selection =
                            TextSelection.fromPosition(
                          TextPosition(offset: widget.controller.text.length),
                        );
                      },
                    ),
                    Expanded(
                      child: TextField(
                        controller: widget.controller,
                        minLines: 1,
                        maxLines: 5,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'مراسلة',
                          hintStyle: TextStyle(color: Colors.white54),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => widget.onSend(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.attach_file_rounded,
                        color: Colors.white60,
                      ),
                      tooltip: 'إرفاق',
                      onPressed: widget.onAttachTap,
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white60,
                      ),
                      tooltip: 'الكاميرا',
                      onPressed: widget.onCameraTap,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, value, _) {
                final hasText = value.text.trim().isNotEmpty;
                final icon = hasText
                    ? Icons.send_rounded
                    : (_isVideoNoteMode
                        ? Icons.videocam_rounded
                        : Icons.mic_rounded);

                return InkWell(
                  onTap: widget.isSending
                      ? null
                      : (hasText
                          ? widget.onSend
                          : (_isVideoNoteMode
                              ? widget.onVideoNoteTap
                              : widget.onMicTap)),
                  onLongPress:
                      (widget.isSending || hasText) ? null : _toggleMediaMode,
                  borderRadius: BorderRadius.circular(26),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: SalalahTheme.shadedCircleDecoration(),
                    child: widget.isSending
                        ? const Padding(
                            padding: EdgeInsets.all(13),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(icon, color: Colors.white, size: 22),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

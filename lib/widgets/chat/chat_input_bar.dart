import 'package:flutter/material.dart';
import '../../services/voice_recorder_service.dart';

class ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onAttachTap;
  final VoidCallback onCameraTap;
  final VoidCallback onMicTap;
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
    this.isRecording = false,
    this.isRecordingPaused = false,
    this.recordingDuration = Duration.zero,
    this.onCancelRecording,
    this.onTogglePauseRecording,
    this.onSendRecording,
  });

  static const Color _surfaceDark = Color(0xFF1F2C34);
  static const Color _waGreenBright = Color(0xFF25D366);
  static const Color _waGreenDeep = Color(0xFF075E54);

  Widget _buildRecordingBar() {
    final durationText = VoiceRecorderService.formatDuration(recordingDuration);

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
                  color: _surfaceDark,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: _waGreenBright.withOpacity(0.45),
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
                      onPressed: isSending ? null : onCancelRecording,
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.fiber_manual_record_rounded,
                      color: isRecordingPaused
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
                      isRecordingPaused ? 'متوقف مؤقتاً' : 'جارٍ التسجيل...',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: Icon(
                        isRecordingPaused
                            ? Icons.mic_rounded
                            : Icons.pause_rounded,
                        color: _waGreenBright,
                      ),
                      tooltip: isRecordingPaused ? 'استئناف' : 'إيقاف مؤقت',
                      onPressed: isSending ? null : onTogglePauseRecording,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: isSending ? null : onSendRecording,
              borderRadius: BorderRadius.circular(26),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [_waGreenBright, _waGreenDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _waGreenBright.withOpacity(0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: isSending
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
    if (isRecording) return _buildRecordingBar();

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
                  color: _surfaceDark,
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
                        controller.text = '${controller.text}😊';
                        controller.selection = TextSelection.fromPosition(
                          TextPosition(offset: controller.text.length),
                        );
                      },
                    ),
                    Expanded(
                      child: TextField(
                        controller: controller,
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
                        onSubmitted: (_) => onSend(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.attach_file_rounded,
                        color: Colors.white60,
                      ),
                      tooltip: 'إرفاق',
                      onPressed: onAttachTap,
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white60,
                      ),
                      tooltip: 'الكاميرا',
                      onPressed: onCameraTap,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final hasText = value.text.trim().isNotEmpty;
                return InkWell(
                  onTap: isSending ? null : (hasText ? onSend : onMicTap),
                  borderRadius: BorderRadius.circular(26),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [_waGreenBright, _waGreenDeep],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: const Color(0xFF69F0AE).withOpacity(0.55),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _waGreenBright.withOpacity(0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: isSending
                        ? const Padding(
                            padding: EdgeInsets.all(13),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            hasText ? Icons.send_rounded : Icons.mic_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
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

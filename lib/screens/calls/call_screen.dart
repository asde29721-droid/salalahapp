import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/call_model.dart';
import '../../services/call_service.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.call,
    required this.isIncoming,
  });

  final CallModel call;
  final bool isIncoming;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141418);
  static const Color _gold = Color(0xFFD4AF37);

  final CallService _callService = CallService();
  bool _isMuted = false;
  bool _isSpeakerOn = false;
  bool _isCameraOff = false;
  bool _isClosing = false;
  int _elapsedSeconds = 0;
  Timer? _durationTimer;

  @override
  void initState() {
    super.initState();
    _isSpeakerOn = widget.call.type == CallType.video;
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    super.dispose();
  }

  void _startTimerIfNeeded() {
    if (_durationTimer != null) return;
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSeconds++);
    });
  }

  String _formatDuration(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _handleEndOrCancel(CallModel current) async {
    if (_isClosing) return;
    _isClosing = true;
    if (current.status == CallStatus.ringing && !widget.isIncoming) {
      await _callService.markMissed(current.callId);
    } else {
      await _callService.endCall(current.callId);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleReject(CallModel current) async {
    if (_isClosing) return;
    _isClosing = true;
    await _callService.rejectCall(current.callId);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleAccept(CallModel current) async {
    await _callService.acceptCall(current.callId);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: StreamBuilder<CallModel?>(
        stream: _callService.watchCall(widget.call.callId),
        initialData: widget.call,
        builder: (context, snapshot) {
          final current = snapshot.data ?? widget.call;

          if (current.status == CallStatus.accepted) {
            _startTimerIfNeeded();
          }

          if ((current.status == CallStatus.ended ||
                  current.status == CallStatus.rejected ||
                  current.status == CallStatus.missed) &&
              !_isClosing) {
            _isClosing = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) Navigator.of(context).pop();
            });
          }

          final peerName = widget.isIncoming
              ? current.callerName
              : current.receiverName;
          final isVideo = current.type == CallType.video;

          String statusText;
          if (current.status == CallStatus.accepted) {
            statusText = _formatDuration(_elapsedSeconds);
          } else if (widget.isIncoming) {
            statusText = isVideo ? 'مكالمة فيديو واردة' : 'مكالمة صوتية واردة';
          } else {
            statusText = 'يرنّ...';
          }

          return Scaffold(
            backgroundColor: _bgDark,
            body: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock, color: Colors.white54, size: 15),
                      const SizedBox(width: 6),
                      Text(
                        'مشفرة تماماً بين الطرفين',
                        style: GoogleFonts.cairo(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  CircleAvatar(
                    radius: 56,
                    backgroundColor: _cardDark,
                    child: Icon(
                      isVideo ? Icons.videocam : Icons.person,
                      size: 54,
                      color: _gold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    peerName,
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    statusText,
                    style: GoogleFonts.cairo(
                      color: _gold,
                      fontSize: 15,
                    ),
                  ),
                  const Spacer(),
                  if (widget.isIncoming &&
                      current.status == CallStatus.ringing)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 42),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _actionCircle(
                            icon: Icons.call_end,
                            label: 'رفض',
                            color: Colors.redAccent,
                            onTap: () => _handleReject(current),
                          ),
                          _actionCircle(
                            icon: isVideo ? Icons.videocam : Icons.call,
                            label: 'رد',
                            color: const Color(0xFF25D366),
                            onTap: () => _handleAccept(current),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _cardDark,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: _gold.withOpacity(0.25)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _controlButton(
                            icon: _isSpeakerOn
                                ? Icons.volume_up
                                : Icons.volume_down,
                            label: 'مكبر الصوت',
                            active: _isSpeakerOn,
                            onTap: () =>
                                setState(() => _isSpeakerOn = !_isSpeakerOn),
                          ),
                          if (isVideo)
                            _controlButton(
                              icon: _isCameraOff
                                  ? Icons.videocam_off
                                  : Icons.videocam,
                              label: 'الكاميرا',
                              active: _isCameraOff,
                              onTap: () =>
                                  setState(() => _isCameraOff = !_isCameraOff),
                            ),
                          _controlButton(
                            icon: _isMuted ? Icons.mic_off : Icons.mic,
                            label: 'كتم الصوت',
                            active: _isMuted,
                            onTap: () => setState(() => _isMuted = !_isMuted),
                          ),
                          _actionCircle(
                            icon: Icons.call_end,
                            label: 'إنهاء',
                            color: Colors.redAccent,
                            onTap: () => _handleEndOrCancel(current),
                          ),
                        ],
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

  Widget _controlButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: active ? _gold : Colors.white12,
            child: Icon(
              icon,
              color: active ? Colors.black : Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _actionCircle({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.cairo(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class VoiceRecorderState {
  final bool isRecording;
  final bool isPaused;
  final Duration duration;

  const VoiceRecorderState({
    this.isRecording = false,
    this.isPaused = false,
    this.duration = Duration.zero,
  });

  VoiceRecorderState copyWith({
    bool? isRecording,
    bool? isPaused,
    Duration? duration,
  }) {
    return VoiceRecorderState(
      isRecording: isRecording ?? this.isRecording,
      isPaused: isPaused ?? this.isPaused,
      duration: duration ?? this.duration,
    );
  }
}

class VoiceRecordingResult {
  final File file;
  final String durationLabel;

  const VoiceRecordingResult({
    required this.file,
    required this.durationLabel,
  });
}

class VoiceRecorderService {
  final AudioRecorder _recorder = AudioRecorder();
  final ValueNotifier<VoiceRecorderState> state =
      ValueNotifier<VoiceRecorderState>(const VoiceRecorderState());

  Timer? _timer;

  static String formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<bool> start() async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) return false;

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/salalah_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: path,
    );

    state.value = const VoiceRecorderState(
      isRecording: true,
      isPaused: false,
      duration: Duration.zero,
    );
    _startTimer();
    return true;
  }

  Future<void> togglePause() async {
    if (!state.value.isRecording) return;
    if (state.value.isPaused) {
      await _recorder.resume();
      state.value = state.value.copyWith(isPaused: false);
      _startTimer();
    } else {
      await _recorder.pause();
      _timer?.cancel();
      state.value = state.value.copyWith(isPaused: true);
    }
  }

  Future<VoiceRecordingResult?> stop() async {
    if (!state.value.isRecording) return null;
    _timer?.cancel();
    final recordedDuration = state.value.duration;
    state.value = const VoiceRecorderState();

    final path = await _recorder.stop();
    if (path == null || path.isEmpty) return null;

    return VoiceRecordingResult(
      file: File(path),
      durationLabel: formatDuration(recordedDuration),
    );
  }

  Future<void> cancel() async {
    if (!state.value.isRecording) return;
    _timer?.cancel();
    state.value = const VoiceRecorderState();

    final path = await _recorder.stop();
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      state.value = state.value.copyWith(
        duration: state.value.duration + const Duration(seconds: 1),
      );
    });
  }

  Future<void> dispose() async {
    _timer?.cancel();
    await _recorder.dispose();
    state.dispose();
  }
}

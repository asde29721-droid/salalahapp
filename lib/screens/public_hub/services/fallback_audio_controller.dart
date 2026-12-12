import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../../../services/media_registry_service.dart';
import '../models/public_audio_station.dart';

class FallbackAudioController extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();

  static const Duration _connectTimeout = Duration(seconds: 5);

  PublicAudioStation? _currentStation;
  bool _isLoading = false;
  bool _isPlaying = false;
  bool _usedFallback = false;
  String? _errorMessage;
  int _requestId = 0;

  PublicAudioStation? get currentStation => _currentStation;
  bool get isLoading => _isLoading;
  bool get isPlaying => _isPlaying;
  bool get usedFallback => _usedFallback;
  String? get errorMessage => _errorMessage;

  FallbackAudioController() {
    _player.playerStateStream.listen((PlayerState state) {
      final bool playingNow =
          state.playing && state.processingState != ProcessingState.completed;
      if (_isPlaying != playingNow) {
        _isPlaying = playingNow;
        notifyListeners();
      }
    });
  }

  Future<void> playStation(PublicAudioStation station) async {
    final int currentRequest = ++_requestId;

    if (_currentStation?.id == station.id && _isPlaying) {
      await stop();
      return;
    }

    _currentStation = station;
    _isLoading = true;
    _isPlaying = false;
    _usedFallback = false;
    _errorMessage = null;
    notifyListeners();

    try {
      await _player.stop();
    } catch (_) {}

    if (currentRequest != _requestId) return;

    final List<String> resolvedUrls =
        await MediaRegistryService.instance.resolveUrls(
      docId: 'radio_streams',
      channelId: station.id,
      fallbackUrls: station.streamUrls,
    );

    if (currentRequest != _requestId) return;

    for (int i = 0; i < resolvedUrls.length; i++) {
      if (currentRequest != _requestId) return;

      final String url = resolvedUrls[i];
      try {
        await _player.setUrl(url).timeout(_connectTimeout);
        if (currentRequest != _requestId) return;

        unawaited(_player.play());
        _isLoading = false;
        _isPlaying = true;
        _usedFallback = i > 0;
        _errorMessage = null;
        notifyListeners();
        return;
      } catch (_) {
        // الانتقال تلقائياً إلى الرابط الاحتياطي التالي
      }
    }

    if (currentRequest != _requestId) return;

    _isLoading = false;
    _isPlaying = false;
    _usedFallback = false;
    _errorMessage = 'تعذر الاتصال بالبث المباشر حالياً، حاول مرة أخرى';
    notifyListeners();
  }

  Future<void> stop() async {
    ++_requestId;
    try {
      await _player.stop();
    } catch (_) {}
    _isLoading = false;
    _isPlaying = false;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    ++_requestId;
    _player.dispose();
    super.dispose();
  }
}

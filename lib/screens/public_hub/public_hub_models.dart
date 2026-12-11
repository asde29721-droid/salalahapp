import 'dart:async';
import 'package:audioplayers/audioplayers.dart';

class PublicMediaChannel {
  final String id;
  final String title;
  final String subtitle;
  final bool isArabic;
  final List<String> streamUrls;

  const PublicMediaChannel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.isArabic,
    required this.streamUrls,
  });
}

class PublicAdhkarItem {
  final String title;
  final String category;
  final String text;
  final String note;
  final bool isArabic;

  const PublicAdhkarItem({
    required this.title,
    required this.category,
    required this.text,
    required this.note,
    required this.isArabic,
  });
}

class FallbackAudioController {
  final AudioPlayer _player = AudioPlayer();
  String? currentChannelId;
  bool isLoading = false;
  bool isPlaying = false;
  String? statusMessage;

  Future<bool> playChannel(
    PublicMediaChannel channel, {
    required void Function() onStateChanged,
  }) async {
    if (currentChannelId == channel.id && isPlaying) {
      await stop(onStateChanged: onStateChanged);
      return true;
    }

    currentChannelId = channel.id;
    isLoading = true;
    isPlaying = false;
    statusMessage = 'جاري الاتصال بالبث...';
    onStateChanged();

    await _player.stop();

    for (var i = 0; i < channel.streamUrls.length; i++) {
      final url = channel.streamUrls[i];
      try {
        await _player
            .play(UrlSource(url))
            .timeout(const Duration(seconds: 6));
        isLoading = false;
        isPlaying = true;
        statusMessage = i == 0 ? 'بث مباشر' : 'بث مباشر (رابط احتياطي)';
        onStateChanged();
        return true;
      } catch (_) {
        continue;
      }
    }

    isLoading = false;
    isPlaying = false;
    statusMessage = 'البث غير متاح مؤقتاً، جرّب قناة أخرى';
    onStateChanged();
    return false;
  }

  Future<void> stop({required void Function() onStateChanged}) async {
    await _player.stop();
    isLoading = false;
    isPlaying = false;
    currentChannelId = null;
    statusMessage = null;
    onStateChanged();
  }

  Future<void> dispose() async {
    await _player.stop();
    await _player.dispose();
  }
}

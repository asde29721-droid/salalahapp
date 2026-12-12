import 'package:cloud_firestore/cloud_firestore.dart';

class MediaRegistryService {
  MediaRegistryService._();
  static final MediaRegistryService instance = MediaRegistryService._();

  static const String _collection = 'media_registry';
  static const Duration _timeout = Duration(seconds: 4);

  final Map<String, Map<String, List<String>>> _cache = {};

  Future>> _fetchOverrides(String docId) async {
    final cached = _cache[docId];
    if (cached != null) {
      return cached;
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection(_collection)
          .doc(docId)
          .get()
          .timeout(_timeout);

      if (!snap.exists) {
        _cache[docId] = const {};
        return const {};
      }

      final data = snap.data();
      if (data == null) {
        _cache[docId] = const {};
        return const {};
      }

      final Map<String, List<String>> parsed = {};
      data.forEach((key, value) {
        if (value is List) {
          final urls = value
              .map((item) => item.toString().trim())
              .where(
                (url) => url.startsWith('http://') || url.startsWith('https://'),
              )
              .toList();
          if (urls.isNotEmpty) {
            parsed[key] = urls;
          }
        }
      });

      _cache[docId] = parsed;
      return parsed;
    } catch (_) {
      return const {};
    }
  }

  Future<List<String>> resolveUrls({
    required String docId,
    required String channelId,
    required List<String> fallbackUrls,
  }) async {
    final overrides = await _fetchOverrides(docId);
    final remote = overrides[channelId];
    if (remote == null || remote.isEmpty) {
      return fallbackUrls;
    }

    final merged = <String>[];
    for (final url in [...remote, ...fallbackUrls]) {
      final trimmed = url.trim();
      if (trimmed.isNotEmpty && !merged.contains(trimmed)) {
        merged.add(trimmed);
      }
    }
    return merged;
  }

  void clearCache() => _cache.clear();
}

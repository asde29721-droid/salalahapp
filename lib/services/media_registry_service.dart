import 'package:cloud_firestore/cloud_firestore.dart';

typedef ChannelOverridesMap = Map<String, List<String>>;

class MediaRegistryService {
  MediaRegistryService._();
  static final MediaRegistryService instance = MediaRegistryService._();

  static const String _collectionName = 'media_registry';
  static const Duration _requestTimeout = Duration(seconds: 4);

  final Map<String, ChannelOverridesMap> _cache = {};

  Future<ChannelOverridesMap> _loadOverrides(String docId) async {
    final cached = _cache[docId];
    if (cached != null) {
      return cached;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection(_collectionName)
          .doc(docId)
          .get()
          .timeout(_requestTimeout);

      if (!snapshot.exists) {
        _cache[docId] = const {};
        return const {};
      }

      final rawData = snapshot.data();
      if (rawData == null) {
        _cache[docId] = const {};
        return const {};
      }

      final ChannelOverridesMap result = {};
      rawData.forEach((key, value) {
        if (value is List) {
          final validUrls = <String>[];
          for (final entry in value) {
            final url = entry.toString().trim();
            final isHttp =
                url.startsWith('http://') || url.startsWith('https://');
            if (isHttp) {
              validUrls.add(url);
            }
          }
          if (validUrls.isNotEmpty) {
            result[key] = validUrls;
          }
        }
      });

      _cache[docId] = result;
      return result;
    } catch (_) {
      return const {};
    }
  }

  Future<List<String>> resolveUrls({
    required String docId,
    required String channelId,
    required List<String> fallbackUrls,
  }) async {
    final overrides = await _loadOverrides(docId);
    final remoteUrls = overrides[channelId];
    if (remoteUrls == null || remoteUrls.isEmpty) {
      return fallbackUrls;
    }

    final merged = <String>[];
    for (final url in remoteUrls) {
      final clean = url.trim();
      if (clean.isNotEmpty && !merged.contains(clean)) {
        merged.add(clean);
      }
    }
    for (final url in fallbackUrls) {
      final clean = url.trim();
      if (clean.isNotEmpty && !merged.contains(clean)) {
        merged.add(clean);
      }
    }
    return merged;
  }

  void clearCache() {
    _cache.clear();
  }
}

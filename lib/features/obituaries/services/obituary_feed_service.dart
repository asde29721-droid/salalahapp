import 'dart:convert';
import 'dart:io';
import '../models/obituary_item.dart';

typedef ObituaryList = List<ObituaryItem>;

class ObituaryFeedService {
  ObituaryFeedService._();

  static final ObituaryFeedService instance = ObituaryFeedService._();

  /// الرابط الرسمي لصفحة مغسلة الرحمة (غيل باوزير)
  static const String facebookPageUrl =
      'https://www.facebook.com/share/1SPxkZbhdU/';

  /// ضع هنا رابط خلاصة RSS المجانية المستخرج من صفحة فيسبوك (مرة واحدة فقط)
  static const String rssFeedUrl = '';

  /// مدة بقاء كل منشور في الشريط بالساعات
  static const int maxVisibilityHours = 5;

  Future<ObituaryList> fetchRecentObituaries() async {
    if (rssFeedUrl.trim().isEmpty) {
      return const <ObituaryItem>[];
    }

    final HttpClient client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 10);

    try {
      final HttpClientRequest request =
          await client.getUrl(Uri.parse(rssFeedUrl.trim()));
      request.headers.set(HttpHeaders.acceptHeader, 'application/xml, text/xml');
      final HttpClientResponse response = await request.close();

      if (response.statusCode != HttpStatus.ok) {
        return const <ObituaryItem>[];
      }

      final String xmlBody = await response.transform(utf8.decoder).join();
      final ObituaryList parsed = _parseRssItems(xmlBody);

      return parsed
          .where((ObituaryItem item) => item.isWithinHours(maxVisibilityHours))
          .toList();
    } catch (_) {
      return const <ObituaryItem>[];
    } finally {
      client.close(force: true);
    }
  }

  ObituaryList _parseRssItems(String xml) {
    final ObituaryList results = <ObituaryItem>[];
    final RegExp itemRegex = RegExp(
      r'<item\b[^>]*>([\s\S]*?)<\/item>',
      caseSensitive: false,
    );

    final Iterable<RegExpMatch> matches = itemRegex.allMatches(xml);
    int index = 0;

    for (final RegExpMatch match in matches) {
      final String block = match.group(1) ?? '';
      final String rawTitle = _extractTag(block, 'title');
      final String rawDesc = _extractTag(block, 'description');
      final String rawLink = _extractTag(block, 'link');
      final String rawDate = _extractTag(block, 'pubDate');

      final String cleanTitle = _cleanText(rawTitle);
      final String cleanDesc = _cleanText(rawDesc);

      if (cleanTitle.isEmpty && cleanDesc.isEmpty) {
        continue;
      }

      final DateTime? pubDate = _parseDate(rawDate);
      if (pubDate == null) {
        continue;
      }

      results.add(
        ObituaryItem(
          id: 'obit_${pubDate.millisecondsSinceEpoch}_$index',
          title: cleanTitle.isNotEmpty ? cleanTitle : cleanDesc,
          details: cleanDesc.isNotEmpty ? cleanDesc : cleanTitle,
          publishedAt: pubDate,
          sourceUrl: rawLink.isNotEmpty ? rawLink : facebookPageUrl,
        ),
      );
      index++;
    }

    results.sort(
      (ObituaryItem a, ObituaryItem b) =>
          b.publishedAt.compareTo(a.publishedAt),
    );
    return results;
  }

  String _extractTag(String block, String tag) {
    final RegExp regex = RegExp(
      '<$tag\\b[^>]*>([\\s\\S]*?)<\\/$tag>',
      caseSensitive: false,
    );
    final RegExpMatch? match = regex.firstMatch(block);
    return match?.group(1)?.trim() ?? '';
  }

  String _cleanText(String raw) {
    String text = raw;
    text = text.replaceAll(RegExp(r'<!\[CDATA\['), '');
    text = text.replaceAll(']]>', '');
    text = text.replaceAll(RegExp(r'<[^>]*>'), ' ');
    text = text
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }

  DateTime? _parseDate(String rawDate) {
    if (rawDate.isEmpty) return null;
    try {
      final String normalized = rawDate.replaceAll('+0000', 'GMT').trim();
      return HttpDate.parse(normalized).toLocal();
    } catch (_) {
      return DateTime.tryParse(rawDate)?.toLocal();
    }
  }
}

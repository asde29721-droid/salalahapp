import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/news_models.dart';
import 'media_registry_service.dart';

class NewsFeedService {
  NewsFeedService._();
  static final NewsFeedService instance = NewsFeedService._();

  static const Duration _timeout = Duration(seconds: 7);
  static const Map<String, String> _headers = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
    'Accept':
        'application/rss+xml, application/atom+xml, application/xml, text/xml;q=0.9, */*;q=0.8',
  };

  static const List<NewsChannel> channels = <NewsChannel>[
    // القنوات العربية (8)
    NewsChannel(
      id: 'aljazeera_ar',
      name: 'الجزيرة',
      isArabic: true,
      feedUrls: <String>[
        'https://www.aljazeera.net/aljazeerarss/a7c186be-1baa-4bd4-9d80-a84db769f779/73d0e1b4-532f-45ef-b135-bfdff8b8cab9',
        'https://www.aljazeera.net/xml/rss/all.xml',
        'https://news.google.com/rss/search?q=site:aljazeera.net&hl=ar&gl=YE&ceid=YE:ar',
      ],
    ),
    NewsChannel(
      id: 'alarabiya_ar',
      name: 'العربية',
      isArabic: true,
      feedUrls: <String>[
        'https://www.alarabiya.net/feed/rss2/ar.xml',
        'https://www.alarabiya.net/feed/rss2/ar/arab-and-world.xml',
        'https://news.google.com/rss/search?q=site:alarabiya.net&hl=ar&gl=SA&ceid=SA:ar',
      ],
    ),
    NewsChannel(
      id: 'alqahera_ar',
      name: 'القاهرة الإخبارية',
      isArabic: true,
      feedUrls: <String>[
        'https://alqaheranews.net/rss',
        'https://alqaheranews.net/feed',
        'https://news.google.com/rss/search?q=site:alqaheranews.net&hl=ar&gl=EG&ceid=EG:ar',
      ],
    ),
    NewsChannel(
      id: 'aljazeera_mubasher',
      name: 'الجزيرة مباشر',
      isArabic: true,
      feedUrls: <String>[
        'https://www.aljazeeramubasher.net/aljazeerarss/a7c186be-1baa-4bd4-9d80-a84db769f779/73d0e1b4-532f-45ef-b135-bfdff8b8cab9',
        'https://www.aljazeeramubasher.net/xml/rss/all.xml',
        'https://news.google.com/rss/search?q=site:aljazeeramubasher.net&hl=ar&gl=YE&ceid=YE:ar',
      ],
    ),
    NewsChannel(
      id: 'bbc_ar',
      name: 'BBC عربي',
      isArabic: true,
      feedUrls: <String>[
        'https://feeds.bbci.co.uk/arabic/rss.xml',
        'https://feeds.bbci.co.uk/arabic/middleeast/rss.xml',
        'https://news.google.com/rss/search?q=site:bbc.com/arabic&hl=ar&gl=YE&ceid=YE:ar',
      ],
    ),
    NewsChannel(
      id: 'skynews_ar',
      name: 'سكاي نيوز عربية',
      isArabic: true,
      feedUrls: <String>[
        'https://www.skynewsarabia.com/rss.xml',
        'https://www.skynewsarabia.com/rss/v1/breaking-news.xml',
        'https://news.google.com/rss/search?q=site:skynewsarabia.com&hl=ar&gl=AE&ceid=AE:ar',
      ],
    ),
    NewsChannel(
      id: 'france24_ar',
      name: 'فرانس 24 عربي',
      isArabic: true,
      feedUrls: <String>[
        'https://www.france24.com/ar/rss',
        'https://www.france24.com/ar/%D8%A7%D9%84%D8%B4%D8%B1%D9%82-%D8%A7%D9%84%D8%A3%D9%88%D8%B3%D8%B7/rss',
        'https://news.google.com/rss/search?q=site:france24.com/ar&hl=ar&gl=YE&ceid=YE:ar',
      ],
    ),
    NewsChannel(
      id: 'rt_ar',
      name: 'RT عربي',
      isArabic: true,
      feedUrls: <String>[
        'https://arabic.rt.com/rss/',
        'https://arabic.rt.com/rss/news/',
        'https://news.google.com/rss/search?q=site:arabic.rt.com&hl=ar&gl=YE&ceid=YE:ar',
      ],
    ),

    // القنوات الإنجليزية (6)
    NewsChannel(
      id: 'aljazeera_en',
      name: 'Al Jazeera',
      isArabic: false,
      feedUrls: <String>[
        'https://www.aljazeera.com/xml/rss/all.xml',
        'https://news.google.com/rss/search?q=site:aljazeera.com&hl=en-US&gl=US&ceid=US:en',
        'https://feeds.bbci.co.uk/news/world/rss.xml',
      ],
    ),
    NewsChannel(
      id: 'bbc_en',
      name: 'BBC News',
      isArabic: false,
      feedUrls: <String>[
        'https://feeds.bbci.co.uk/news/world/rss.xml',
        'https://feeds.bbci.co.uk/news/rss.xml',
        'https://news.google.com/rss/search?q=site:bbc.com/news&hl=en-US&gl=US&ceid=US:en',
      ],
    ),
    NewsChannel(
      id: 'cnn_en',
      name: 'CNN',
      isArabic: false,
      feedUrls: <String>[
        'https://rss.cnn.com/rss/edition_world.rss',
        'https://rss.cnn.com/rss/edition.rss',
        'https://news.google.com/rss/search?q=site:cnn.com&hl=en-US&gl=US&ceid=US:en',
      ],
    ),
    NewsChannel(
      id: 'skynews_en',
      name: 'Sky News',
      isArabic: false,
      feedUrls: <String>[
        'https://feeds.skynews.com/feeds/rss/world.xml',
        'https://feeds.skynews.com/feeds/rss/home.xml',
        'https://news.google.com/rss/search?q=site:news.sky.com&hl=en-US&gl=GB&ceid=GB:en',
      ],
    ),
    NewsChannel(
      id: 'france24_en',
      name: 'France 24',
      isArabic: false,
      feedUrls: <String>[
        'https://www.france24.com/en/rss',
        'https://www.france24.com/en/middle-east/rss',
        'https://news.google.com/rss/search?q=site:france24.com/en&hl=en-US&gl=US&ceid=US:en',
      ],
    ),
    NewsChannel(
      id: 'dw_en',
      name: 'DW News',
      isArabic: false,
      feedUrls: <String>[
        'https://rss.dw.com/rdf/rss-en-world',
        'https://rss.dw.com/xml/rss-en-all',
        'https://news.google.com/rss/search?q=site:dw.com/en&hl=en-US&gl=US&ceid=US:en',
      ],
    ),
  ];

  static const List<String> _breakingFallbackUrls = <String>[
    'https://www.aljazeera.net/aljazeerarss/a7c186be-1baa-4bd4-9d80-a84db769f779/73d0e1b4-532f-45ef-b135-bfdff8b8cab9',
    'https://feeds.bbci.co.uk/arabic/rss.xml',
    'https://www.skynewsarabia.com/rss.xml',
    'https://news.google.com/rss?hl=ar&gl=YE&ceid=YE:ar',
  ];

  Future<NewsFeedResult> fetchChannelFeed(NewsChannel channel) async {
    final List<String> resolvedUrls =
        await MediaRegistryService.instance.resolveUrls(
      docId: 'news_feeds',
      channelId: channel.id,
      fallbackUrls: channel.feedUrls,
    );

    for (int i = 0; i < resolvedUrls.length; i++) {
      final String url = resolvedUrls[i];
      final List<NewsItem> items = await _fetchFromUrl(url);
      if (items.isNotEmpty) {
        return NewsFeedResult(
          items: items,
          usedFallback: i > 0,
          activeUrl: url,
        );
      }
    }

    return const NewsFeedResult(
      items: <NewsItem>[],
      usedFallback: false,
      activeUrl: '',
    );
  }

  Future<List<String>> fetchBreakingHeadlines() async {
    final List<String> urls = await MediaRegistryService.instance.resolveUrls(
      docId: 'news_feeds',
      channelId: 'breaking_ticker',
      fallbackUrls: _breakingFallbackUrls,
    );

    for (final String url in urls) {
      final List<NewsItem> items = await _fetchFromUrl(url);
      if (items.isNotEmpty) {
        return items.take(8).map((NewsItem item) => item.title).toList();
      }
    }
    return const <String>[];
  }

  Future<List<NewsItem>> _fetchFromUrl(String url) async {
    try {
      final http.Response response = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(_timeout);

      if (response.statusCode != 200) {
        return const <NewsItem>[];
      }

      final String body = utf8.decode(response.bodyBytes, allowMalformed: true);
      return _parseXmlFeed(body);
    } catch (_) {
      return const <NewsItem>[];
    }
  }

  List<NewsItem> _parseXmlFeed(String xmlText) {
    final List<NewsItem> items = <NewsItem>[];
    final RegExp blockRegex = RegExp(
      r'<(item|entry)\b[^>]*>([\s\S]*?)</\1>',
      caseSensitive: false,
    );

    for (final RegExpMatch match in blockRegex.allMatches(xmlText)) {
      final String block = match.group(2) ?? '';
      final String title = _cleanText(_extractTag(block, 'title'));
      if (title.isEmpty) {
        continue;
      }

      String link = _cleanText(_extractTag(block, 'link'));
      if (link.isEmpty) {
        link = _extractAtomHref(block);
      }

      String date = _cleanText(_extractTag(block, 'pubDate'));
      if (date.isEmpty) {
        date = _cleanText(_extractTag(block, 'updated'));
      }
      if (date.isEmpty) {
        date = _cleanText(_extractTag(block, 'dc:date'));
      }

      items.add(NewsItem(title: title, link: link, date: date));
      if (items.length >= 25) {
        break;
      }
    }

    return items;
  }

  String _extractTag(String source, String tagName) {
    final RegExp tagRegex = RegExp(
      '<$tagName\\b[^>]*>([\\s\\S]*?)</$tagName>',
      caseSensitive: false,
    );
    final RegExpMatch? match = tagRegex.firstMatch(source);
    return match?.group(1) ?? '';
  }

  String _extractAtomHref(String source) {
    final RegExp hrefRegex = RegExp(
      '<link\\b[^>]*href=["\']([^"\']+)["\'][^>]*>',
      caseSensitive: false,
    );
    final RegExpMatch? match = hrefRegex.firstMatch(source);
    return match?.group(1)?.trim() ?? '';
  }

  String _cleanText(String raw) {
    String text = raw.trim();
    text = text.replaceAll(RegExp(r'<!\[CDATA\[([\s\S]*?)\]\]>'), r'$1');
    text = text.replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = text
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }
}

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart' as xml;

class _NewsChannel {
  final String name;
  final String url;

  const _NewsChannel(this.name, this.url);
}

class _NewsItem {
  final String title;
  final String link;
  final String date;

  const _NewsItem({
    required this.title,
    required this.link,
    required this.date,
  });
}

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  // 14 قناة إخبارية: القنوات العربية أولاً (من اليمين) تليها القنوات الإنجليزية
  static const _channels = [
    // --- القنوات العربية (8 قنوات) ---
    _NewsChannel(
      'الجزيرة',
      'https://www.aljazeera.net/aljazeerarss/a7c186be-1baa-4bd4-9d80-a84db769f779/73d0e1b4-532f-45ef-b135-bfdff8b8cab9',
    ),
    _NewsChannel(
      'العربية',
      'https://www.alarabiya.net/.mrss/ar.xml',
    ),
    _NewsChannel(
      'القاهرة الإخبارية',
      'https://www.youm7.com/rss/SectionRss?SectionID=65',
    ),
    _NewsChannel(
      'الجزيرة مباشر',
      'https://mubasher.aljazeera.net/rss.xml',
    ),
    _NewsChannel(
      'BBC عربي',
      'https://feeds.bbci.co.uk/arabic/rss.xml',
    ),
    _NewsChannel(
      'سكاي نيوز عربية',
      'https://www.skynewsarabia.com/web/rss/2/rss.xml',
    ),
    _NewsChannel(
      'فرانس 24 عربي',
      'https://www.france24.com/ar/rss',
    ),
    _NewsChannel(
      'RT عربي',
      'https://arabic.rt.com/rss/',
    ),
    // --- القنوات الإنجليزية (6 قنوات) ---
    _NewsChannel(
      'Al Jazeera',
      'https://www.aljazeera.com/xml/rss/all.xml',
    ),
    _NewsChannel(
      'BBC News',
      'https://feeds.bbci.co.uk/news/rss.xml',
    ),
    _NewsChannel(
      'CNN',
      'https://rss.cnn.com/rss/edition.rss',
    ),
    _NewsChannel(
      'Sky News',
      'https://feeds.skynews.com/feeds/rss/world.xml',
    ),
    _NewsChannel(
      'France 24',
      'https://www.france24.com/en/rss',
    ),
    _NewsChannel(
      'DW News',
      'https://rss.dw.com/rdf/rss-en-all',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: _channels.length,
        child: Scaffold(
          backgroundColor: const Color(0xFF0A0A0C),
          appBar: AppBar(
            backgroundColor: const Color(0xFF141419),
            foregroundColor: Colors.white,
            title: const Text(
              'غرفة الأخبار العالمية (14 قناة)',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: const Color(0xFFD4AF37),
              labelColor: const Color(0xFFD4AF37),
              unselectedLabelColor: Colors.white70,
              tabs: _channels.map((c) => Tab(text: c.name)).toList(),
            ),
          ),
          body: Column(
            children: [
              const NewsTicker(),
              Expanded(
                child: TabBarView(
                  children: _channels
                      .map((c) => NewsListView(feedUrl: c.url))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NewsTicker extends StatefulWidget {
  const NewsTicker({super.key});
  @override
  State<NewsTicker> createState() => _NewsTickerState();
}

class _NewsTickerState extends State<NewsTicker> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;
  List<String> _headlines = ['جاري تحميل الأخبار العاجلة...'];

  @override
  void initState() {
    super.initState();
    _fetchHeadlines();
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!mounted || _headlines.isEmpty) return;
      _currentPage = (_currentPage + 1) % _headlines.length;
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _fetchHeadlines() async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://www.aljazeera.net/aljazeerarss/a7c186be-1baa-4bd4-9d80-a84db769f779/73d0e1b4-532f-45ef-b135-bfdff8b8cab9',
        ),
        headers: const {'User-Agent': 'Mozilla/5.0 SalalahHub/1.0'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && mounted) {
        final decoded = utf8.decode(response.bodyBytes, allowMalformed: true);
        final document = xml.XmlDocument.parse(decoded);
        final items = document.findAllElements('item').take(10);
        final titles = items
            .map((node) => node.findElements('title').first.innerText.trim())
            .where((t) => t.isNotEmpty)
            .toList();
        if (titles.isNotEmpty) {
          setState(() {
            _currentPage = 0;
            _headlines = titles;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _headlines = ['تابع أحدث الأخبار العاجلة من 14 قناة عالمية مباشرة.'];
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: double.infinity,
      color: const Color(0xFF991B1B),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'عاجل:',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _headlines.length,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                return Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _headlines[index],
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class NewsListView extends StatefulWidget {
  final String feedUrl;
  const NewsListView({super.key, required this.feedUrl});
  @override
  State<NewsListView> createState() => _NewsListViewState();
}

class _NewsListViewState extends State<NewsListView> {
  late Future<List<_NewsItem>> _newsFuture;

  @override
  void initState() {
    super.initState();
    _newsFuture = _fetchNews();
  }

  Future<List<_NewsItem>> _fetchNews() async {
    try {
      final response = await http.get(
        Uri.parse(widget.feedUrl),
        headers: const {
          'User-Agent': 'Mozilla/5.0 SalalahHub/1.0',
          'Accept': 'application/rss+xml, application/xml, text/xml, */*',
        },
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) return [];
      final decoded = utf8.decode(response.bodyBytes, allowMalformed: true);
      final document = xml.XmlDocument.parse(decoded);

      final items = document.findAllElements('item');
      if (items.isNotEmpty) {
        return items
            .map(
              (node) => _NewsItem(
                title: node.findElements('title').isNotEmpty
                    ? node.findElements('title').first.innerText.trim()
                    : '',
                link: node.findElements('link').isNotEmpty
                    ? node.findElements('link').first.innerText.trim()
                    : '',
                date: node.findElements('pubDate').isNotEmpty
                    ? node.findElements('pubDate').first.innerText.trim()
                    : '',
              ),
            )
            .where((item) => item.title.isNotEmpty && item.link.isNotEmpty)
            .toList();
      }

      // دعم صيغة Atom (<entry>) لبعض القنوات العالمية
      final entries = document.findAllElements('entry');
      return entries
          .map((node) {
            final linkEl = node.findElements('link').isNotEmpty
                ? node.findElements('link').first
                : null;
            final href = linkEl?.getAttribute('href')?.trim() ??
                linkEl?.innerText.trim() ??
                '';
            return _NewsItem(
              title: node.findElements('title').isNotEmpty
                  ? node.findElements('title').first.innerText.trim()
                  : '',
              link: href,
              date: node.findElements('updated').isNotEmpty
                  ? node.findElements('updated').first.innerText.trim()
                  : '',
            );
          })
          .where((item) => item.title.isNotEmpty && item.link.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _openArticle(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح الخبر')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<_NewsItem>>(
      future: _newsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFD4AF37)),
          );
        }
        final newsList = snapshot.data ?? [];
        if (newsList.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'تعذر تحميل موجز هذه القناة حالياً',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _newsFuture = _fetchNews();
                    });
                  },
                  icon: const Icon(Icons.refresh, color: Color(0xFFD4AF37)),
                  label: const Text(
                    'إعادة المحاولة',
                    style: TextStyle(color: Color(0xFFD4AF37)),
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: newsList.length,
          separatorBuilder: (_, __) => const Divider(color: Colors.white12),
          itemBuilder: (context, index) {
            final item = newsList[index];
            return ListTile(
              title: Text(
                item.title,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
              subtitle: item.date.isNotEmpty
                  ? Text(
                      item.date,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    )
                  : null,
              trailing: const Icon(
                Icons.open_in_new,
                color: Color(0xFFD4AF37),
                size: 18,
              ),
              onTap: () => _openArticle(item.link),
            );
          },
        );
      },
    );
  }
}

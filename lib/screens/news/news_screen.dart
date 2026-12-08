import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart' as xml;

// ==========================================
// 5. شاشة الأخبار (12 قناة + شريط عاجل تلقائي)
// ==========================================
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
  final _channels = [
    {
      'name': 'الجزيرة',
      'url':
          'https://www.aljazeera.net/aljazeerarss/a7c186be-1baa-4bd4-9d80-a84db769f779/73d0e1b4-532f-45ef-b135-bfdff8b8cab9',
    },
    {'name': 'العربية', 'url': 'https://www.alarabiya.net/tools/rss'},
    {'name': 'BBC عربي', 'url': 'https://feeds.bbci.co.uk/arabic/rss.xml'},
    {
      'name': 'سكاي نيوز',
      'url': 'https://www.skynewsarabia.com/web/rss/2/rss.xml',
    },
    {'name': 'رويترز عربي', 'url': 'https://www.reuters.com/ar/rss'},
    {'name': 'فرانس 24 عربي', 'url': 'https://www.france24.com/ar/rss'},
    {'name': 'Al Jazeera', 'url': 'https://www.aljazeera.com/xml/rss/all.xml'},
    {'name': 'BBC News', 'url': 'https://feeds.bbci.co.uk/news/rss.xml'},
    {'name': 'CNN', 'url': 'http://rss.cnn.com/rss/edition.rss'},
    {
      'name': 'Reuters',
      'url':
          'https://www.reutersagency.com/feed/?best-topics=world&post_type=best',
    },
    {'name': 'Sky News', 'url': 'https://feeds.skynews.com/feeds/rss/world.xml'},
    {'name': 'France 24', 'url': 'https://www.france24.com/en/rss'},
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _channels.length,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        appBar: AppBar(
          backgroundColor: const Color(0xFF075E54),
          title: const Text(
            'غرفة الأخبار العالمية',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: const Color(0xFFD4AF37),
            labelColor: const Color(0xFFD4AF37),
            unselectedLabelColor: Colors.white70,
            tabs: _channels.map((c) => Tab(text: c['name'])).toList(),
          ),
        ),
        body: Column(
          children: [
            const NewsTicker(),
            Expanded(
              child: TabBarView(
                children: _channels
                    .map((c) => NewsListView(feedUrl: c['url']!))
                    .toList(),
              ),
            ),
          ],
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
      if (_currentPage < _headlines.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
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
      );
      if (response.statusCode == 200 && mounted) {
        final document = xml.XmlDocument.parse(response.body);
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
          _headlines = ['تعذر جلب الأخبار العاجلة حالياً.'];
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
      color: Colors.red[900],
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
                    style: const TextStyle(color: Colors.white, fontSize: 14),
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
      final response = await http.get(Uri.parse(widget.feedUrl));
      if (response.statusCode == 200) {
        final document = xml.XmlDocument.parse(response.body);
        final items = document.findAllElements('item');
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
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<void> _openArticle(String url) async {
    final uri = Uri.parse(url);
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
          return const Center(
            child: Text(
              'لا توجد أخبار متاحة حالياً',
              style: TextStyle(color: Colors.white70),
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

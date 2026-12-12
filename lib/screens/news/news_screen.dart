import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/news_models.dart';
import '../../services/news_feed_service.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  static const Color _bgDark = Color(0xFF0A0E17);
  static const Color _cardDark = Color(0xFF131A29);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _emerald = Color(0xFF10B981);

  final List<NewsChannel> _channels = NewsFeedService.channels;
  late NewsChannel _selectedChannel;

  List<NewsItem> _items = <NewsItem>[];
  List<String> _breakingHeadlines = <String>[];
  bool _isLoading = true;
  bool _usedFallback = false;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _selectedChannel = _channels.first;
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait(<Future<void>>[
      _loadChannel(_selectedChannel),
      _loadBreaking(),
    ]);
  }

  Future<void> _loadBreaking() async {
    final List<String> headlines =
        await NewsFeedService.instance.fetchBreakingHeadlines();
    if (!mounted) return;
    setState(() {
      _breakingHeadlines = headlines;
    });
  }

  Future<void> _loadChannel(NewsChannel channel) async {
    final int token = ++_loadToken;
    setState(() {
      _selectedChannel = channel;
      _isLoading = true;
      _usedFallback = false;
    });

    final NewsFeedResult result =
        await NewsFeedService.instance.fetchChannelFeed(channel);

    if (!mounted || token != _loadToken) return;
    setState(() {
      _items = result.items;
      _usedFallback = result.usedFallback;
      _isLoading = false;
    });
  }

  Future<void> _openArticle(String url) async {
    if (url.isEmpty) return;
    final Uri? uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          elevation: 0,
          title: Text(
            'غرفة الأخبار العالمية',
            style: GoogleFonts.cairo(
              color: _gold,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          actions: <Widget>[
            IconButton(
              icon: const Icon(Icons.refresh, color: _gold),
              onPressed: () => _loadChannel(_selectedChannel),
              tooltip: 'تحديث',
            ),
          ],
        ),
        body: Column(
          children: <Widget>[
            if (_breakingHeadlines.isNotEmpty) _buildBreakingBar(),
            _buildChannelsBar(),
            if (_usedFallback && !_isLoading) _buildFallbackBanner(),
            Expanded(
              child: RefreshIndicator(
                color: _gold,
                backgroundColor: _cardDark,
                onRefresh: () => _loadChannel(_selectedChannel),
                child: _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakingBar() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF7F1D1D),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.redAccent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'عاجل',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _breakingHeadlines.first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelsBar() {
    return Container(
      height: 54,
      color: _cardDark,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _channels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final NewsChannel channel = _channels[index];
          final bool isSelected = channel.id == _selectedChannel.id;
          return ChoiceChip(
            label: Text(
              channel.name,
              style: GoogleFonts.cairo(
                color: isSelected ? _bgDark : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 12,
              ),
            ),
            selected: isSelected,
            selectedColor: _gold,
            backgroundColor: const Color(0xFF1D263B),
            side: BorderSide(
              color: isSelected ? _gold : Colors.white12,
            ),
            onSelected: (_) => _loadChannel(channel),
          );
        },
      ),
    );
  }

  Widget _buildFallbackBanner() {
    return Container(
      width: double.infinity,
      color: const Color.fromRGBO(16, 185, 129, 0.14),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: <Widget>[
          const Icon(Icons.verified_user, color: _emerald, size: 16),
          const SizedBox(width: 6),
          Text(
            'تم التحويل تلقائياً إلى الرابط الاحتياطي المستقر',
            style: GoogleFonts.cairo(
              color: _emerald,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _gold),
      );
    }

    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          SizedBox(
            height: 280,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Icons.wifi_off, color: Colors.white38, size: 42),
                  const SizedBox(height: 10),
                  Text(
                    'تعذر جلب الأخبار حالياً، اسحب للأسفل لإعادة المحاولة',
                    style: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: _items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int index) {
        final NewsItem item = _items[index];
        return InkWell(
          onTap: () => _openArticle(item.link),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _cardDark,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.title,
                  textDirection: _selectedChannel.isArabic
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
                if (item.date.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.date,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.open_in_new,
                        color: _gold,
                        size: 15,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

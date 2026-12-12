import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/obituary_item.dart';
import '../services/obituary_feed_service.dart';

class ObituaryTickerBar extends StatefulWidget {
  const ObituaryTickerBar({super.key});

  @override
  State<ObituaryTickerBar> createState() => _ObituaryTickerBarState();
}

class _ObituaryTickerBarState extends State<ObituaryTickerBar> {
  static const Color _cardDark = Color(0xFF131A29);
  static const Color _slateBadge = Color(0xFF475569);
  static const Color _gold = Color(0xFFD4AF37);

  final ObituaryFeedService _service = ObituaryFeedService.instance;
  final ScrollController _scrollController = ScrollController();

  ObituaryList _items = const <ObituaryItem>[];
  int _currentIndex = 0;

  Timer? _rotationTimer;
  Timer? _refreshTimer;
  Timer? _scrollTimer;

  @override
  void initState() {
    super.initState();
    _loadObituaries();

    // التناوب بين المنشورات كل 5 دقائق
    _rotationTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (!mounted) return;
      _pruneExpiredAndRotate();
    });

    // تحديث الخلاصة تلقائياً كل 10 دقائق
    _refreshTimer = Timer.periodic(const Duration(minutes: 10), (_) {
      _loadObituaries();
    });

    // تحريك الشريط بنعومة مستمرة
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 45), (_) {
      _tickScroll();
    });
  }

  Future<void> _loadObituaries() async {
    final ObituaryList fetched = await _service.fetchRecentObituaries();
    if (!mounted) return;
    setState(() {
      _items = fetched;
      if (_items.isEmpty) {
        _currentIndex = 0;
      } else {
        _currentIndex = _currentIndex % _items.length;
      }
    });
    _resetScrollPosition();
  }

  void _pruneExpiredAndRotate() {
    final ObituaryList valid = _items
        .where(
          (ObituaryItem item) =>
              item.isWithinHours(ObituaryFeedService.maxVisibilityHours),
        )
        .toList();

    setState(() {
      _items = valid;
      if (_items.isEmpty) {
        _currentIndex = 0;
      } else {
        _currentIndex = (_currentIndex + 1) % _items.length;
      }
    });
    _resetScrollPosition();
  }

  void _resetScrollPosition() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _tickScroll() {
    if (!_scrollController.hasClients || _items.isEmpty) return;
    final double maxExtent = _scrollController.position.maxScrollExtent;
    if (maxExtent <= 0) return;

    final double nextOffset = _scrollController.offset + 1.2;
    if (nextOffset >= maxExtent) {
      _scrollController.jumpTo(0);
    } else {
      _scrollController.jumpTo(nextOffset);
    }
  }

  void _showDetails(BuildContext context, ObituaryItem item) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: _cardDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: _slateBadge.withAlpha(180)),
            ),
            title: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _slateBadge,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'مغسلة الرحمة',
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
                    'إعلان وفاة - غيل باوزير',
                    style: GoogleFonts.cairo(
                      color: _gold,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Text(
                item.details,
                style: GoogleFonts.cairo(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.7,
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  'إغلاق',
                  style: GoogleFonts.cairo(color: _gold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _rotationTimer?.cancel();
    _refreshTimer?.cancel();
    _scrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      return const SizedBox.shrink();
    }

    final ObituaryItem current = _items[_currentIndex % _items.length];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: InkWell(
        onTap: () => _showDetails(context, current),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _cardDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _slateBadge.withAlpha(150)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _slateBadge,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'وفيات غيل باوزير',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '${current.title}   •   إنا لله وإنا إليه راجعون   •   اضغط للتفاصيل',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

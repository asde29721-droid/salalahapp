class NewsChannel {
  final String id;
  final String name;
  final bool isArabic;
  final List<String> feedUrls;

  const NewsChannel({
    required this.id,
    required this.name,
    required this.isArabic,
    required this.feedUrls,
  });

  NewsChannel copyWith({List<String>? feedUrls}) {
    return NewsChannel(
      id: id,
      name: name,
      isArabic: isArabic,
      feedUrls: feedUrls ?? this.feedUrls,
    );
  }
}

class NewsItem {
  final String title;
  final String link;
  final String date;

  const NewsItem({
    required this.title,
    required this.link,
    required this.date,
  });
}

class NewsFeedResult {
  final List<NewsItem> items;
  final bool usedFallback;
  final String activeUrl;

  const NewsFeedResult({
    required this.items,
    required this.usedFallback,
    required this.activeUrl,
  });
}

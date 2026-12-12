class ObituaryItem {
  final String id;
  final String title;
  final String details;
  final DateTime publishedAt;
  final String sourceUrl;

  const ObituaryItem({
    required this.id,
    required this.title,
    required this.details,
    required this.publishedAt,
    required this.sourceUrl,
  });

  bool isWithinHours(int maxHours) {
    final Duration diff = DateTime.now().difference(publishedAt);
    return !diff.isNegative && diff.inMinutes <= (maxHours * 60);
  }
}

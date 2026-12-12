class PublicAudioStation {
  final String id;
  final String name;
  final String subtitle;
  final List<String> streamUrls;

  const PublicAudioStation({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.streamUrls,
  });
}

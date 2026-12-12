import 'package:flutter/material.dart';

class LiveTvChannel {
  final String id;
  final String nameAr;
  final String subtitleAr;
  final String badgeAr;
  final IconData icon;
  final Color accentColor;
  final List<String> streamUrls;

  const LiveTvChannel({
    required this.id,
    required this.nameAr,
    required this.subtitleAr,
    required this.badgeAr,
    required this.icon,
    required this.accentColor,
    required this.streamUrls,
  });
}

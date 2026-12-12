import 'package:flutter/material.dart';
import '../models/live_tv_channel.dart';

class IslamicLiveChannels {
  IslamicLiveChannels._();

  static const List<LiveTvChannel> all = <LiveTvChannel>[
    LiveTvChannel(
      id: 'makkah_haram_24',
      nameAr: 'الحرم المكي مباشر',
      subtitleAr: 'بث حي على مدار 24 ساعة',
      badgeAr: 'مباشر 24/7',
      icon: Icons.mosque_rounded,
      accentColor: Color(0xFFD4AF37),
      streamUrls: <String>[
        'https://win.holol.com/live/quran/playlist.m3u8',
        'https://shls-live-enc.edgenextcdn.net/out/v1/2d55f233636d4b37846c04248918676d/index.m3u8',
      ],
    ),
    LiveTvChannel(
      id: 'madinah_sunnah_24',
      nameAr: 'المسجد النبوي مباشر',
      subtitleAr: 'قناة السنة النبوية 24 ساعة',
      badgeAr: 'مباشر 24/7',
      icon: Icons.nightlight_round,
      accentColor: Color(0xFF10B981),
      streamUrls: <String>[
        'https://win.holol.com/live/sunnah/playlist.m3u8',
        'https://shls-live-enc.edgenextcdn.net/out/v1/85240891439340989673c207314957f8/index.m3u8',
      ],
    ),
    LiveTvChannel(
      id: 'quran_tv_live_1',
      nameAr: 'القرآن الكريم - تلاوات',
      subtitleAr: 'بث قرآني متواصل بجودة عالية',
      badgeAr: 'قرآن كريم',
      icon: Icons.menu_book_rounded,
      accentColor: Color(0xFF0EA5E9),
      streamUrls: <String>[
        'https://svs.itworkscdn.net/smc4sportslive/smc4.smil/playlist.m3u8',
        'https://win.holol.com/live/quran/playlist.m3u8',
      ],
    ),
    LiveTvChannel(
      id: 'almajd_quran_live',
      nameAr: 'المجد للقرآن الكريم',
      subtitleAr: 'تلاوات مختارة على مدار الساعة',
      badgeAr: 'قرآن كريم',
      icon: Icons.auto_stories_rounded,
      accentColor: Color(0xFF8B5CF6),
      streamUrls: <String>[
        'https://shls-live-enc.edgenextcdn.net/out/v1/a1b2c3d4e5f6/index.m3u8',
        'https://win.holol.com/live/quran/playlist.m3u8',
      ],
    ),
  ];
}

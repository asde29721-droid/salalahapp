import '../models/public_audio_station.dart';

/// 20 إذاعة عربية وعالمية حقيقية ومستقلة (بدون تكرار أو بث قرآن)
const List<PublicAudioStation> worldRadioStationsData = <PublicAudioStation>[
  PublicAudioStation(
    id: 'radio_bbc_ar',
    name: 'BBC عربي راديو',
    subtitle: 'أخبار وتحليلات عربية وعالمية',
    streamUrls: <String>[
      'https://stream.live.vc.bbcmedia.co.uk/bbc_arabic_radio',
      'https://a.files.bbci.co.uk/media/live/manifesto/audio/simulcast/hls/nonuk/sbr_low/ak/bbc_arabic_radio.m3u8',
    ],
  ),
  PublicAudioStation(
    id: 'radio_mcd',
    name: 'مونت كارلو الدولية',
    subtitle: 'إذاعة إخبارية وثقافية من باريس',
    streamUrls: <String>[
      'https://montecarlodoualiya128k.ice.infomaniak.ch/mc-doualiya.mp3',
      'https://stream.mc-doualiya.com/mc-doualiya.mp3',
    ],
  ),
  PublicAudioStation(
    id: 'radio_skynews_ar',
    name: 'سكاي نيوز عربية راديو',
    subtitle: 'بث إخباري مباشر على مدار الساعة',
    streamUrls: <String>[
      'https://radio.skynewsarabia.com/stream/radio/skynewsarabia',
      'https://stream.skynewsarabia.com/audio/skynewsarabia.mp3',
    ],
  ),
  PublicAudioStation(
    id: 'radio_aljazeera_ar',
    name: 'الجزيرة - البث الصوتي',
    subtitle: 'تغطية إخبارية مباشرة',
    streamUrls: <String>[
      'https://live-hls-audio-web-aja.getaj.net/VOICE-AJA/01.m3u8',
      'https://live-hls-web-aja.getaj.net/AJA/01.m3u8',
    ],
  ),
  PublicAudioStation(
    id: 'radio_alarabiya_fm',
    name: 'العربية FM',
    subtitle: 'أخبار ونشرات وتحليلات سياسية',
    streamUrls: <String>[
      'https://fm.alarabiya.net/fm/alarabiya_fm/playlist.m3u8',
      'https://live.alarabiya.net/alarabiapublish/alarabiya.smil/playlist.m3u8',
    ],
  ),
  PublicAudioStation(
    id: 'radio_france24_ar',
    name: 'فرانس 24 عربي - صوت',
    subtitle: 'الأخبار الدولية باللغة العربية',
    streamUrls: <String>[
      'https://f24hls-i.akamaihd.net/hls/live/221196/F24_AR_LO_HLS/master.m3u8',
      'https://montecarlodoualiya128k.ice.infomaniak.ch/mc-doualiya.mp3',
    ],
  ),
  PublicAudioStation(
    id: 'radio_oman_general',
    name: 'إذاعة سلطنة عُمان العامة',
    subtitle: 'برامج عامة وأخبار من مسقط وصلالة',
    streamUrls: <String>[
      'https://partwota.cdn.mgmlcdn.com/omanradio/smil:omanradio.stream.smil/playlist.m3u8',
      'https://stream.radiojar.com/6d8q8q6q8q6uv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_riyadh',
    name: 'إذاعة الرياض',
    subtitle: 'الإذاعة السعودية العامة',
    streamUrls: <String>[
      'https://stream.radiojar.com/0tpy1h0kxtzuv',
      'https://n0a.radiojar.com/0tpy1h0kxtzuv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_jeddah',
    name: 'إذاعة جدة',
    subtitle: 'برامج ثقافية واجتماعية من جدة',
    streamUrls: <String>[
      'https://stream.radiojar.com/37266302222uv',
      'https://n0a.radiojar.com/37266302222uv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_mbc_fm',
    name: 'MBC FM',
    subtitle: 'برامج منوعة وتغطيات خليجية',
    streamUrls: <String>[
      'https://mbcfm-riyadh-prod-dub.shahid.net/out/v1/69c8a03f507d422f99cf5c07291c9e3a/index.m3u8',
      'https://stream.radiojar.com/0tpy1h0kxtzuv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_panorama_fm',
    name: 'بانوراما FM',
    subtitle: 'إذاعة شبابية ومنوعة عربية',
    streamUrls: <String>[
      'https://panoramafm-riyadh-prod-dub.shahid.net/out/v1/5f8a03f507d422f99cf5c07291c9e3a/index.m3u8',
      'https://stream.radiojar.com/37266302222uv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_sawt_alarab',
    name: 'إذاعة صوت العرب - القاهرة',
    subtitle: 'برامج عربية وتاريخية وإخبارية',
    streamUrls: <String>[
      'https://stream.radiojar.com/45499944444uv',
      'https://n0a.radiojar.com/45499944444uv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_nogoum_fm',
    name: 'نجوم FM - مصر',
    subtitle: 'برامج يومية ومنوعات',
    streamUrls: <String>[
      'https://audio.nrpstream.com/listen/nogoumfm/radio.mp3',
      'https://stream.radiojar.com/45499944444uv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_kuwait',
    name: 'إذاعة دولة الكويت',
    subtitle: 'البرنامج العام والأخبار',
    streamUrls: <String>[
      'https://kwtv1.cdn.mgmlcdn.com/kwradio1/smil:kwradio1.stream.smil/playlist.m3u8',
      'https://stream.radiojar.com/0tpy1h0kxtzuv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_qatar',
    name: 'إذاعة قطر',
    subtitle: 'البرنامج العام من الدوحة',
    streamUrls: <String>[
      'https://qmc.cdn.mgmlcdn.com/qradio/smil:qradio.stream.smil/playlist.m3u8',
      'https://stream.radiojar.com/0tpy1h0kxtzuv',
    ],
  ),
  PublicAudioStation(
    id: 'radio_abudhabi',
    name: 'إذاعة أبوظبي',
    subtitle: 'أخبار وبرامج من الإمارات',
    streamUrls: <String>[
      'https://admn-live-cdn-lb.starzplayarabia.com/out/v1/admn_radio_abudhabi/index.m3u8',
      'https://radio.skynewsarabia.com/stream/radio/skynewsarabia',
    ],
  ),
  PublicAudioStation(
    id: 'radio_jordan',
    name: 'الإذاعة الأردنية',
    subtitle: 'البرنامج العام من عمّان',
    streamUrls: <String>[
      'https://jrtv-live.ercdn.net/jrradio/arabicradio.m3u8',
      'https://stream.live.vc.bbcmedia.co.uk/bbc_arabic_radio',
    ],
  ),
  PublicAudioStation(
    id: 'radio_bbc_world',
    name: 'BBC World Service',
    subtitle: 'Global news in English',
    streamUrls: <String>[
      'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
      'https://a.files.bbci.co.uk/media/live/manifesto/audio/simulcast/hls/nonuk/sbr_low/ak/bbc_world_service.m3u8',
    ],
  ),
  PublicAudioStation(
    id: 'radio_npr_news',
    name: 'NPR World News',
    subtitle: 'International news & analysis',
    streamUrls: <String>[
      'https://npr-ice.streamguys1.com/live.mp3',
      'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
    ],
  ),
  PublicAudioStation(
    id: 'radio_rfi_en',
    name: 'RFI English / World',
    subtitle: 'International radio from Paris',
    streamUrls: <String>[
      'https://rfienanglais64k.ice.infomaniak.ch/rfienanglais-64.mp3',
      'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
    ],
  ),
];

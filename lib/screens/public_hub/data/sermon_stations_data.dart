import '../models/public_audio_station.dart';

/// 20 قناة للمواعظ والدروس والخطب والأحاديث بروابط احتياطية مستقلة
const List<PublicAudioStation> sermonStationsData = <PublicAudioStation>[
  PublicAudioStation(
    id: 'sermon_tafsir',
    name: 'إذاعة التفسير الميسر',
    subtitle: 'تفسير آيات القرآن الكريم',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/tafseer',
      'https://Qurango.net/radio/tafseer',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_shaarawy',
    name: 'خواطر الشيخ محمد متولي الشعراوي',
    subtitle: 'تفسير وخواطر إيمانية',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/mohammed_metwally_alshaarawi',
      'https://Qurango.net/radio/mohammed_metwally_alshaarawi',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_seerah',
    name: 'إذاعة السيرة النبوية',
    subtitle: 'دروس في سيرة النبي ﷺ',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/fi_zilal_alsiyra',
      'https://Qurango.net/radio/fi_zilal_alsiyra',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_sahaba',
    name: 'صور من حياة الصحابة',
    subtitle: 'سير ومواقف الصحابة الكرام',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/sahabah',
      'https://Qurango.net/radio/sahabah',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_fatawa',
    name: 'إذاعة الفتاوى الشرعية',
    subtitle: 'إجابات وفتاوى فقهية ميسرة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/fatwa',
      'https://Qurango.net/radio/fatwa',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_hadith',
    name: 'إذاعة الحديث النبوي الشريف',
    subtitle: 'شرح الأحاديث الصحيحة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/hadith',
      'https://Qurango.net/radio/hadith',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_adhkar_sabah',
    name: 'إذاعة أذكار الصباح',
    subtitle: 'أذكار وأدعية الصباح المأثورة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/athkar_sabah',
      'https://Qurango.net/radio/athkar_sabah',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_adhkar_masa',
    name: 'إذاعة أذكار المساء',
    subtitle: 'أذكار وأدعية المساء المأثورة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/athkar_masa',
      'https://Qurango.net/radio/athkar_masa',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_ruqyah',
    name: 'إذاعة الرقية الشرعية',
    subtitle: 'الرقية الشرعية من الكتاب والسنة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/roqiah',
      'https://Qurango.net/radio/roqiah',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_short_tafsir',
    name: 'المختصر في تفسير القرآن',
    subtitle: 'تفسير موجز وواضح للآيات',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/mukhtasar_altafsir',
      'https://Qurango.net/radio/mukhtasar_altafsir',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_heart_softeners',
    name: 'تلاوات ومواعظ خاشعة',
    subtitle: 'مواعظ مؤثرة وترقيق للقلوب',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/salma',
      'https://Qurango.net/radio/salma',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_baqarah',
    name: 'سورة البقرة - تلاوات متواصلة',
    subtitle: 'بث متواصل لسورة البقرة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/albaqarah',
      'https://Qurango.net/radio/albaqarah',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_dua',
    name: 'إذاعة الأدعية المأثورة',
    subtitle: 'أدعية مختارة من الكتاب والسنة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/duaa',
      'https://Qurango.net/radio/duaa',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_aqeedah',
    name: 'دروس العقيدة الإسلامية',
    subtitle: 'شروح ميسرة في أصول العقيدة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/tafseer',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_fiqh',
    name: 'دروس الفقه والعبادات',
    subtitle: 'أحكام الصلاة والصيام والمعاملات',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/fatwa',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_akhlaq',
    name: 'دروس الأخلاق والآداب',
    subtitle: 'تزكية النفس والآداب الإسلامية',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/sahabah',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_ramadan',
    name: 'دروس ومواعظ رمضانية',
    subtitle: 'نفحات إيمانية ومجالس ذكر',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/tarateel',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_hajj',
    name: 'أحكام الحج والعمرة',
    subtitle: 'مناسك وتوجيهات لضيوف الرحمن',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/takbeer',
      'https://Qurango.net/radio/takbeer',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_family',
    name: 'الأسرة المسلمة والتربية',
    subtitle: 'توجيهات تربوية وأسرية نافعة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/fi_zilal_alsiyra',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'sermon_friday',
    name: 'خطب ومواعظ الجمعة',
    subtitle: 'مختارات من خطب الجمعة المؤثرة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/mix',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
];

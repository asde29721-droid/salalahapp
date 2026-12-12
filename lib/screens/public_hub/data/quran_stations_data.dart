import '../models/public_audio_station.dart';

/// 20 إذاعة بث مباشر للقرآن الكريم بروابط احتياطية موزعة على خوادم متعددة
const List<PublicAudioStation> quranStationsData = <PublicAudioStation>[
  PublicAudioStation(
    id: 'quran_makkah',
    name: 'إذاعة القرآن الكريم - مكة المكرمة',
    subtitle: 'بث مباشر من الحرم المكي',
    streamUrls: <String>[
      'https://stream.radiojar.com/4wqre23fytzuv',
      'https://backup.qurango.net/radio/tarateel',
      'https://Qurango.net/radio/tarateel',
    ],
  ),
  PublicAudioStation(
    id: 'quran_cairo',
    name: 'إذاعة القرآن الكريم - القاهرة',
    subtitle: 'تلاوات وبرامج إذاعية على مدار الساعة',
    streamUrls: <String>[
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
      'https://n0a.radiojar.com/8s5u5tpdtwzuv',
      'https://backup.qurango.net/radio/mix',
    ],
  ),
  PublicAudioStation(
    id: 'quran_abdulbasit',
    name: 'الشيخ عبدالباسط عبدالصمد',
    subtitle: 'تلاوات مجودة ومرتلة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/abdulbasit_abdulsamad_mojawwad',
      'https://Qurango.net/radio/abdulbasit_abdulsamad_mojawwad',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_minshawi',
    name: 'الشيخ محمد صديق المنشاوي',
    subtitle: 'المصحف المرتل والمجود',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/mohammed_siddiq_alminshawi',
      'https://Qurango.net/radio/mohammed_siddiq_alminshawi',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_husary',
    name: 'الشيخ محمود خليل الحصري',
    subtitle: 'المصحف المرتل برواية حفص',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/mahmoud_khalil_alhussary',
      'https://Qurango.net/radio/mahmoud_khalil_alhussary',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_sudais',
    name: 'الشيخ عبدالرحمن السديس',
    subtitle: 'تلاوات الحرم المكي الشريف',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/abdulrahman_alsudaes',
      'https://Qurango.net/radio/abdulrahman_alsudaes',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_shuraim',
    name: 'الشيخ سعود الشريم',
    subtitle: 'تلاوات خاشعة ومرتلة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/saud_alshuraim',
      'https://Qurango.net/radio/saud_alshuraim',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_alafasy',
    name: 'الشيخ مشاري راشد العفاسي',
    subtitle: 'المصحف المرتل كامل',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/mishary_alafasi',
      'https://Qurango.net/radio/mishary_alafasi',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_maher',
    name: 'الشيخ ماهر المعيقلي',
    subtitle: 'تلاوات مرتلة على مدار الساعة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/maher',
      'https://Qurango.net/radio/maher',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_dosari',
    name: 'الشيخ ياسر الدوسري',
    subtitle: 'تلاوات خاشعة ومؤثرة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/yasser_aldosari',
      'https://Qurango.net/radio/yasser_aldosari',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_qatami',
    name: 'الشيخ ناصر القطامي',
    subtitle: 'تلاوات مرتلة وخاشعة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/nasser_alqatami',
      'https://Qurango.net/radio/nasser_alqatami',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_ghamdi',
    name: 'الشيخ سعد الغامدي',
    subtitle: 'المصحف المرتل كامل',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/saad_alghamdi',
      'https://Qurango.net/radio/saad_alghamdi',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_ajmi',
    name: 'الشيخ أحمد بن علي العجمي',
    subtitle: 'تلاوات مرتلة على مدار الساعة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/ahmad_alajmy',
      'https://Qurango.net/radio/ahmad_alajmy',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_abbad',
    name: 'الشيخ فارس عباد',
    subtitle: 'المصحف المرتل كامل',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/fares_abbad',
      'https://Qurango.net/radio/fares_abbad',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_abkar',
    name: 'الشيخ إدريس أبكر',
    subtitle: 'تلاوات خاشعة ومؤثرة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/idrees_abkr',
      'https://Qurango.net/radio/idrees_abkr',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_juhany',
    name: 'الشيخ عبدالله عواد الجهني',
    subtitle: 'تلاوات من الحرم المكي',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/abdullah_aljuhany',
      'https://Qurango.net/radio/abdullah_aljuhany',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_jibril',
    name: 'الشيخ محمد جبريل',
    subtitle: 'تلاوات وأدعية خاشعة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/mohammed_jibreel',
      'https://Qurango.net/radio/mohammed_jibreel',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_hudhaify',
    name: 'الشيخ علي الحذيفي',
    subtitle: 'تلاوات من المسجد النبوي',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/ali_alhuthaifi',
      'https://Qurango.net/radio/ali_alhuthaifi',
      'https://stream.radiojar.com/4wqre23fytzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_basfar',
    name: 'الشيخ عبدالله بصفر',
    subtitle: 'المصحف المرتل كامل',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/abdullah_basfer',
      'https://Qurango.net/radio/abdullah_basfer',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  PublicAudioStation(
    id: 'quran_tablawi',
    name: 'الشيخ محمد محمود الطبلاوي',
    subtitle: 'تلاوات نادرة ومجودة',
    streamUrls: <String>[
      'https://backup.qurango.net/radio/mohammad_altablaway',
      'https://Qurango.net/radio/mohammad_altablaway',
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
];

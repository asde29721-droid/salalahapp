import 'public_hub_models.dart';

class PublicHubData {
  static const List<String> _quranFallback = [
    'https://backup.qurango.net/radio/tarateel',
    'https://backup.qurango.net/radio/mix',
  ];

  static const List<PublicMediaChannel> quranChannels = [
    PublicMediaChannel(
      id: 'q_ar_1',
      title: 'إذاعة القرآن الكريم — مكة المكرمة',
      subtitle: 'تلاوات متواصلة على مدار الساعة',
      isArabic: true,
      streamUrls: ['https://backup.qurango.net/radio/mix', ..._quranFallback],
    ),
    PublicMediaChannel(
      id: 'q_ar_2',
      title: 'الشيخ عبد الباسط عبد الصمد',
      subtitle: 'تلاوة مجودة ومرتلة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/abdulbasit_abdulsamad_mojawwad',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_ar_3',
      title: 'الشيخ مشاري راشد العفاسي',
      subtitle: 'المصحف المرتل',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/mishary_alafasi',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_ar_4',
      title: 'الشيخ ماهر المعيقلي',
      subtitle: 'تلاوة خاشعة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/maher',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_ar_5',
      title: 'الشيخ سعود الشريم',
      subtitle: 'تلاوة الحرم المكي',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/saud_alshuraim',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_ar_6',
      title: 'الشيخ عبد الرحمن السديس',
      subtitle: 'المصحف المرتل',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/abdulrahman_alsudaes',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_ar_7',
      title: 'الشيخ محمود خليل الحصري',
      subtitle: 'المصحف المعلم والمرتل',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/mahmoud_khalil_alhussary',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_ar_8',
      title: 'الشيخ محمد صديق المنشاوي',
      subtitle: 'تلاوة مرتلة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/mohammed_siddiq_alminshawi',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_ar_9',
      title: 'الشيخ سعد الغامدي',
      subtitle: 'المصحف المرتل',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/saad_alghamdi',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_ar_10',
      title: 'الشيخ ياسر الدوسري',
      subtitle: 'تلاوات مختارة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/yasser_aldosari',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_11',
      title: 'Quran Translation — English Radio 1',
      subtitle: 'Recitation with English meaning',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/translation_quran_english_1',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_12',
      title: 'Quran Translation — English Radio 2',
      subtitle: 'Continuous English translation',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/translation_quran_english_2',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_13',
      title: 'Quran Translation — English Radio 3',
      subtitle: 'Selected Surahs & commentary',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/translation_quran_english_3',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_14',
      title: 'Calm Recitation — Global Stream',
      subtitle: 'Peaceful Quran recitation',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/salma',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_15',
      title: 'Short Surahs — Global Stream',
      subtitle: 'Short chapters continuous stream',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/qasr_alsuwar',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_16',
      title: 'Tarateel — Global Stream',
      subtitle: 'Melodious Quran recitations',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/tarateel',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_17',
      title: 'Al-Afasy — International Stream',
      subtitle: 'Full Mushaf recitation',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/mishary_alafasi',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_18',
      title: 'Al-Minshawi — International Stream',
      subtitle: 'Classic Tajweed recitation',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/mohammed_siddiq_alminshawi',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_19',
      title: 'Al-Hussary — Learning Stream',
      subtitle: 'Clear Tajweed for learners',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/mahmoud_khalil_alhussary',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'q_en_20',
      title: 'Al-Ghamdi — International Stream',
      subtitle: '24/7 Quran broadcast',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/saad_alghamdi',
        ..._quranFallback,
      ],
    ),
  ];

  static const List<PublicAdhkarItem> adhkarItems = [
    PublicAdhkarItem(
      title: 'ذكر الصباح',
      category: 'أذكار الصباح',
      text: 'الحمد لله وحده، والصلاة والسلام على من لا نبي بعده، اللهم بك أصبحنا وبك أمسينا وبك نحيا وبك نموت وإليك النشور.',
      note: 'يُقرأ مرة واحدة صباحاً',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'ذكر المساء',
      category: 'أذكار المساء',
      text: 'اللهم بك أمسينا وبك أصبحنا وبك نحيا وبك نموت وإليك المصير.',
      note: 'يُقرأ مرة واحدة مساءً',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'سيد الاستغفار',
      category: 'استغفار',
      text: 'اللهم أنت ربي لا إله إلا أنت، خلقتني وأنا عبدك، أستغفرك وأتوب إليك فاغفر لي فإنه لا يغفر الذنوب إلا أنت.',
      note: 'صباحاً ومساءً بيقين',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'التسبيح والتحميد',
      category: 'ذكر مطلق',
      text: 'سبحان الله وبحمده، سبحان الله العظيم.',
      note: 'يُكرر مائة مرة أو ما تيسر',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'الحوقلة',
      category: 'تفويض وتوكل',
      text: 'لا حول ولا قوة إلا بالله العلي العظيم.',
      note: 'كنز من كنوز الجنة',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'الصلاة على النبي ﷺ',
      category: 'صلاة وسلام',
      text: 'اللهم صلِّ وسلم وبارك على نبينا محمد وعلى آله وصحبه أجمعين.',
      note: 'عشر مرات صباحاً ومساءً',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'دعاء الرزق والبركة',
      category: 'أدعية يومية',
      text: 'اللهم إني أسألك علماً نافعاً ورزقاً طيباً وعملاً متقبلاً.',
      note: 'بعد صلاة الفجر',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'دعاء الخروج من المنزل',
      category: 'أذكار اليوم',
      text: 'بسم الله، توكلت على الله، ولا حول ولا قوة إلا بالله.',
      note: 'عند مغادرة المنزل',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'دعاء السفر والعمل',
      category: 'السفر',
      text: 'اللهم هون علينا سفرنا هذا واطوِ عنا بعده، اللهم أنت الصاحب في السفر والخليفة في الأهل.',
      note: 'عند ركوب المركبة أو السفر',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'دعاء النوم',
      category: 'أذكار النوم',
      text: 'باسمك اللهم أموت وأحيا، اللهم قني عذابك يوم تبعث عبادك.',
      note: 'قبل النوم',
      isArabic: true,
    ),
    PublicAdhkarItem(
      title: 'Morning Gratitude',
      category: 'Morning',
      text: 'O Allah, by You we enter the morning and by You we enter the evening; by You we live and to You is the return.',
      note: 'Recited once each morning',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Evening Remembrance',
      category: 'Evening',
      text: 'O Allah, by You we reach the evening and by You we live and die, and to You is our final return.',
      note: 'Recited once each evening',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Seeking Forgiveness',
      category: 'Istighfar',
      text: 'O Allah, You are my Lord, none has the right to be worshipped except You. Forgive me, for none forgives sins except You.',
      note: 'Morning and evening',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Glory & Praise',
      category: 'Tasbih',
      text: 'Glory be to Allah and praise Him; Glory be to Allah the Supreme.',
      note: 'Repeat 100 times daily',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Reliance on Allah',
      category: 'Trust',
      text: 'There is no power and no strength except with Allah, the Most High, the Most Great.',
      note: 'A treasure of Paradise',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Blessings on the Prophet',
      category: 'Salawat',
      text: 'O Allah, send peace and blessings upon our Prophet Muhammad, his family, and his companions.',
      note: '10 times morning & evening',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Beneficial Knowledge & Provision',
      category: 'Daily Dua',
      text: 'O Allah, I ask You for beneficial knowledge, goodly provision, and accepted deeds.',
      note: 'After Fajr prayer',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Leaving Home',
      category: 'Daily',
      text: 'In the name of Allah, I place my trust in Allah, and there is no power nor strength except with Allah.',
      note: 'When stepping outside',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Travel & Journey',
      category: 'Travel',
      text: 'O Allah, make this journey easy for us, be our Companion on the road, and safeguard our family.',
      note: 'When starting a trip',
      isArabic: false,
    ),
    PublicAdhkarItem(
      title: 'Before Sleep',
      category: 'Sleep',
      text: 'In Your name, O Allah, I die and I live. Protect me on the Day You resurrect Your servants.',
      note: 'Recited before sleeping',
      isArabic: false,
    ),
  ];

  static const List<PublicMediaChannel> sermonsChannels = [
    PublicMediaChannel(
      id: 's_ar_1',
      title: 'إذاعة السيرة النبوية',
      subtitle: 'دروس ومواقف من السيرة العطرة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/fi_zilal_alsiyra',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_2',
      title: 'إذاعة التفسير الميسر',
      subtitle: 'تفسير الآيات بأسلوب واضح',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/tafseer',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_3',
      title: 'إذاعة الفتاوى الشرعية',
      subtitle: 'أسئلة وأجوبة فقهية',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/fatawa',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_4',
      title: 'إذاعة أذكار الصباح والمساء',
      subtitle: 'أذكار مسموعة خاشعة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/athkar_sabah',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_5',
      title: 'إذاعة الرقية الشرعية',
      subtitle: 'آيات وأدعية السكينة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/roqiah',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_6',
      title: 'إذاعة آيات السكينة',
      subtitle: 'تلاوات ومواعظ للطمأنينة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/sakeenah',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_7',
      title: 'إذاعة صور من حياة الصحابة',
      subtitle: 'سير ومواقف الصحابة الكرام',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/sahabah',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_8',
      title: 'إذاعة تكبيرات ومواسم الخير',
      subtitle: 'نفحات إيمانية متواصلة',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/eid',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_9',
      title: 'إذاعة التلاوات الخاشعة والمواعظ',
      subtitle: 'مختارات إيمانية',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/salma',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_ar_10',
      title: 'إذاعة أذكار المساء المسموعة',
      subtitle: 'طمأنينة المساء',
      isArabic: true,
      streamUrls: [
        'https://backup.qurango.net/radio/athkar_masa',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_11',
      title: 'Prophetic Biography — English',
      subtitle: 'Seerah & reflections',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/translation_quran_english_1',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_12',
      title: 'Quran Reflections — English',
      subtitle: 'Meaning & guidance',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/translation_quran_english_2',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_13',
      title: 'Daily Wisdom & Reminders',
      subtitle: 'Spiritual talks stream',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/translation_quran_english_3',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_14',
      title: 'Peace & Serenity Stream',
      subtitle: 'Calm spiritual listening',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/sakeenah',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_15',
      title: 'Morning Remembrance Audio',
      subtitle: 'Audio Adhkar broadcast',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/athkar_sabah',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_16',
      title: 'Evening Remembrance Audio',
      subtitle: 'Calm evening Adhkar',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/athkar_masa',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_17',
      title: 'Ruqyah & Healing Verses',
      subtitle: 'Continuous spiritual stream',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/roqiah',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_18',
      title: 'Stories of the Companions',
      subtitle: 'Inspirational biographies',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/sahabah',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_19',
      title: 'Concise Tafsir Broadcast',
      subtitle: 'Clear explanation stream',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/tafseer',
        ..._quranFallback,
      ],
    ),
    PublicMediaChannel(
      id: 's_en_20',
      title: 'Selected Spiritual Lectures',
      subtitle: '24/7 educational broadcast',
      isArabic: false,
      streamUrls: [
        'https://backup.qurango.net/radio/fi_zilal_alsiyra',
        ..._quranFallback,
      ],
    ),
  ];

  static const List<String> _radioFallback = [
    'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
    'https://backup.qurango.net/radio/mix',
  ];

  static const List<PublicMediaChannel> worldRadioChannels = [
    PublicMediaChannel(
      id: 'r_ar_1',
      title: 'بي بي سي عربي — راديو مباشر',
      subtitle: 'أخبار وتحليلات دولية بالعربية',
      isArabic: true,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_arabic_radio',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_2',
      title: 'مونت كارلو الدولية',
      subtitle: 'إذاعة إخبارية وثقافية عربية',
      isArabic: true,
      streamUrls: [
        'https://montecarlodoualiya128k.ice.infomaniak.ch/mc-doualiya.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_3',
      title: 'إذاعة صوت العرب — بث مفتوح',
      subtitle: 'برامج ثقافية وإخبارية',
      isArabic: true,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_arabic_radio',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_4',
      title: 'إذاعة الأخبار الاقتصادية العربية',
      subtitle: 'متابعة الأسواق والمال',
      isArabic: true,
      streamUrls: [
        'https://montecarlodoualiya128k.ice.infomaniak.ch/mc-doualiya.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_5',
      title: 'إذاعة الخليج الثقافية',
      subtitle: 'بث عربي مفتوح',
      isArabic: true,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_arabic_radio',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_6',
      title: 'إذاعة الشرق الأوسط للأخبار',
      subtitle: 'نشرات وتحليلات',
      isArabic: true,
      streamUrls: [
        'https://montecarlodoualiya128k.ice.infomaniak.ch/mc-doualiya.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_7',
      title: 'إذاعة الجزيرة العربية — ثقافة',
      subtitle: 'بث مفتوح على مدار الساعة',
      isArabic: true,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_arabic_radio',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_8',
      title: 'إذاعة الأعمال والتجارة العربية',
      subtitle: 'تقارير اقتصادية',
      isArabic: true,
      streamUrls: [
        'https://montecarlodoualiya128k.ice.infomaniak.ch/mc-doualiya.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_9',
      title: 'إذاعة التراث والأدب العربي',
      subtitle: 'برامج ثقافية مفتوحة',
      isArabic: true,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_arabic_radio',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_ar_10',
      title: 'إذاعة العلوم والمعرفة العربية',
      subtitle: 'بث ثقافي وعلمي',
      isArabic: true,
      streamUrls: [
        'https://montecarlodoualiya128k.ice.infomaniak.ch/mc-doualiya.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_11',
      title: 'BBC World Service',
      subtitle: 'Global news & analysis',
      isArabic: false,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_12',
      title: 'NPR News Live',
      subtitle: 'US & international public radio',
      isArabic: false,
      streamUrls: [
        'https://npr-ice.streamguys1.com/live.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_13',
      title: 'RFI English',
      subtitle: 'International news from Paris',
      isArabic: false,
      streamUrls: [
        'https://rfienanglais64k.ice.infomaniak.ch/rfienanglais-64.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_14',
      title: 'France 24 English Audio',
      subtitle: '24/7 international news',
      isArabic: false,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_15',
      title: 'Global Business Radio',
      subtitle: 'Finance & markets live',
      isArabic: false,
      streamUrls: [
        'https://npr-ice.streamguys1.com/live.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_16',
      title: 'World Science & Tech Radio',
      subtitle: 'Innovation & global reports',
      isArabic: false,
      streamUrls: [
        'https://rfienanglais64k.ice.infomaniak.ch/rfienanglais-64.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_17',
      title: 'European Public Radio',
      subtitle: 'European affairs & culture',
      isArabic: false,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_18',
      title: 'Asia-Pacific World Stream',
      subtitle: 'Regional news & economy',
      isArabic: false,
      streamUrls: [
        'https://npr-ice.streamguys1.com/live.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_19',
      title: 'Global Culture & Documentary',
      subtitle: 'Public educational broadcast',
      isArabic: false,
      streamUrls: [
        'https://rfienanglais64k.ice.infomaniak.ch/rfienanglais-64.mp3',
        ..._radioFallback,
      ],
    ),
    PublicMediaChannel(
      id: 'r_en_20',
      title: 'International Headlines 24/7',
      subtitle: 'Continuous English world news',
      isArabic: false,
      streamUrls: [
        'https://stream.live.vc.bbcmedia.co.uk/bbc_world_service',
        ..._radioFallback,
      ],
    ),
  ];
}

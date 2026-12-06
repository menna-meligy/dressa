part of 'strings.dart';

/// Arabic, addressed to a woman. Written in plain modern Arabic; wording
/// should be reviewed by a native speaker before launch.
class SAr extends S {
  const SAr();

  // Dart's weekday: 1 is Monday.
  static const _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  static const _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// Arabic counts differently for one, two, three-to-ten and above.
  static String _count(
    int n, {
    required String one,
    required String two,
    required String few,
    required String many,
  }) {
    if (n == 1) return one;
    if (n == 2) return two;
    if (n >= 3 && n <= 10) return '$n $few';
    return '$n $many';
  }

  @override
  String get tabToday => 'اليوم';
  @override
  String get tabCloset => 'الخزانة';
  @override
  String get tabMirror => 'المرآة';
  @override
  String get tabTrips => 'السفر';
  @override
  String get tabShop => 'التسوّق';

  @override
  String get tagline => 'خزانتكِ، منسّقة على مقاس يومكِ.';
  @override
  String get askName => 'بماذا نناديكِ؟';
  @override
  String get firstNameHint => 'الاسم الأول';
  @override
  String get openWardrobe => 'افتحي خزانتي';

  @override
  String greeting(DateTime now, String name) {
    final hello = now.hour < 5
        ? 'ما زلتِ مستيقظة'
        : now.hour < 12
        ? 'صباح الخير'
        : 'مساء الخير';
    return name.isEmpty ? hello : '$hello يا $name';
  }

  @override
  String dateLine(DateTime now) =>
      '${_weekdays[now.weekday - 1]} ${now.day} ${_months[now.month - 1]}';

  @override
  String weatherLine(Weather weather, {Mood? mood}) {
    final extra = weather.rain
        ? ' وممطر'
        : weather.windy
        ? ' ورياح'
        : '';
    final where = weather.place == null ? '' : ' في القاهرة';
    final day = switch (bandFor(weather.feelsLike, mood: mood)) {
      Band.freezing => 'يوم المعطف الثقيل',
      Band.cold => 'يوم الطبقات',
      Band.mild => 'يوم السترة الخفيفة',
      Band.warm => 'يوم الطبقة الواحدة',
      Band.hot => 'يوم الملابس الخفيفة',
    };
    return '${weather.feelsLike.round()}°$extra$where · $day';
  }

  @override
  String get weatherUnavailable => 'الطقس غير متاح';
  @override
  String get yourProfile => 'ملفّكِ';
  @override
  String get qFeel => 'كيف تودّين أن تشعري اليوم؟';
  @override
  String get qWhere => 'إلى أين أنتِ ذاهبة؟';
  @override
  String get qColour => 'ألوان معيّنة؟';
  @override
  String get optional => 'اختياري';
  @override
  String get getMeDressed => 'نسّقي لي إطلالتي';
  @override
  String get threeTaps => 'ثلاث لمسات سريعة وتكونين جاهزة.';
  @override
  String get oneMoreTap => 'لمسة واحدة بعد.';
  @override
  String get outfitHere => 'هنا ستُعلَّق إطلالتكِ';
  @override
  String get outfitHereBody =>
      'أضيفي بعض القطع من خزانتكِ، وتُنسَّق إطلالة اليوم ممّا تملكين.';
  @override
  String get addFirstPieces => 'أضيفي قطعكِ الأولى';
  @override
  String get todaysLookNoted => 'إطلالة اليوم. سنتذكّرها للمرّات القادمة.';
  @override
  String get wearingToday => 'أرتديها اليوم';
  @override
  String get changedMind => 'غيّرت رأيي';
  @override
  String get almostThere => 'اقتربنا';
  @override
  String get almostThereBody =>
      'الإطلالة تحتاج فستانًا، أو قطعة علوية وقطعة سفلية. أضيفيها وتظهر '
      'إطلالة اليوم هنا.';
  @override
  String get openCloset => 'افتحي خزانتكِ';
  @override
  String get wearingThis => 'سأرتدي هذه';
  @override
  String get showAnother => 'إطلالة أخرى';
  @override
  String get change => 'تغيير';

  String _phase(CyclePhase p) => switch (p) {
    CyclePhase.menstrual => 'الدورة',
    CyclePhase.follicular => 'الجُرَيبية',
    CyclePhase.ovulatory => 'الإباضة',
    CyclePhase.luteal => 'الأصفرية',
  };

  String _leaning(CyclePhase p) => switch (p) {
    CyclePhase.menstrual => 'تميل إلى المريح والداكن',
    CyclePhase.follicular => 'تميل إلى الفاتح والمشرق',
    CyclePhase.ovulatory => 'تميل إلى الجريء والأنيق',
    CyclePhase.luteal => 'تميل إلى الناعم والبسيط',
  };

  @override
  String phaseLine(CyclePhase phase) =>
      'مرحلة ${_phase(phase)} · ${_leaning(phase)}';

  @override
  String stylingLine(engine.Outfit outfit, engine.OutfitRequest r) {
    final opener = switch (r.mood) {
      Mood.cozy => 'دفء وراحة',
      Mood.bold => 'جرأة بلا تردّد',
      Mood.soft => 'قوّة ناعمة',
      Mood.powerful => 'حضور واثق',
      Mood.playful => 'لمسة مرح',
      Mood.calm => 'هدوء واتّزان',
      Mood.romantic => 'لمسة رومانسية',
      Mood.lowEffort => 'بلا مجهود، وأنيقة مع ذلك',
      null => 'إطلالة مرتّبة',
    };
    final occasion = switch (r.occasion) {
      Occasion.work => 'ليوم عمل',
      Occasion.date => 'لموعد',
      Occasion.party => 'لحفلة',
      Occasion.restaurant => 'لعشاء في الخارج',
      Occasion.casual => 'لنزهة',
      Occasion.home => 'ليوم في البيت',
    };
    final String layers;
    if (outfit.missingOuter) {
      layers = r.rain
          ? 'المطر متوقّع ولا توجد طبقة خارجية في خزانتكِ بعد.'
          : 'الجو بارد ولا توجد طبقة خارجية في خزانتكِ بعد.';
    } else if (outfit.outerwear != null) {
      layers = switch (r.band) {
        Band.freezing => 'الطبقة الخارجية تتكفّل بالدفء.',
        Band.cold => 'طبقات، لتخلعي واحدة في الداخل.',
        _ => r.rain ? 'طبقة فوقها للمطر.' : 'طبقة خفيفة إن برد الجو.',
      };
    } else {
      layers = switch (r.band) {
        Band.hot => 'خفيفة ومريحة للحرّ.',
        Band.warm => 'طبقة واحدة تكفي اليوم.',
        _ => 'بسيطة.',
      };
    }
    return '$opener $occasion. $layers';
  }

  @override
  String get secTops => 'القطع العلوية والفساتين';
  @override
  String get secOuter => 'المعاطف والسترات';
  @override
  String get secBottoms => 'القطع السفلية';
  @override
  String get secShoesBags => 'الأحذية والحقائب والإكسسوارات';
  @override
  String get yourWardrobe => 'خزانتكِ';
  @override
  String pieces(int n) => n == 0
      ? 'لا قطع بعد'
      : _count(n, one: 'قطعة واحدة', two: 'قطعتان', few: 'قطع', many: 'قطعة');
  @override
  String get closetEmptyHint =>
      'أضيفي بعض القطع العلوية وقطعة سفلية وحذاءً وطبقة خارجية، ويبدأ '
      'التنسيق.';
  @override
  String get addPiece => 'أضيفي قطعة';
  @override
  String pieceSummary(ClosetItem item) =>
      '${category(item.category)}، ${warmth(item.warmth)}، '
      '${formality(item.formality)}';
  @override
  String get removeFromCloset => 'إزالة من الخزانة';
  @override
  String get takePhoto => 'التقطي صورة';
  @override
  String get choosePhotos => 'اختاري من صوركِ';
  @override
  String get photoUnreadable => 'تعذّرت قراءة الصورة. جرّبي صورة أخرى.';
  @override
  String get newPiece => 'قطعة جديدة';
  @override
  String get colourPicked => 'اللون مأخوذ من الصورة';
  @override
  String get backgroundRemoved => 'أُزيلت الخلفية';
  @override
  String get whatIsIt => 'ما هي؟';
  @override
  String get howWarm => 'ما مدى دفئها؟';
  @override
  String get howDressy => 'ما مدى أناقتها؟';
  @override
  String get pickWhat => 'اختاري نوع القطعة';
  @override
  String get hangItUp => 'علّقيها';
  @override
  String get cuttingOut => 'نقصّ قطعتكِ من الصورة';
  @override
  String foundPieces(int n) => 'في هذه الصورة $n قطع';
  @override
  String get addSeparately => 'أضيفي كل قطعة على حدة';
  @override
  String get keepAsOne => 'اتركيها قطعة واحدة';
  @override
  String pieceOf(int i, int n) => 'القطعة $i من $n';
  @override
  String hungUp(String summary) => 'عُلّقت: $summary. المسيها للتعديل.';
  @override
  String hungUpMany(int n) => 'عُلّقت $n قطع. المسي أي قطعة لتعديلها.';
  @override
  String get useSample => 'استخدمي صورة تجريبية';
  @override
  String get dropHint => 'أو اسحبي صورة إلى هذه النافذة، أو الصقيها.';

  @override
  String get noCamera => 'لا توجد كاميرا في هذا الجهاز.';
  @override
  String get cameraFailed =>
      'تعذّر فتح الكاميرا. تحقّقي من إذن الكاميرا في الإعدادات.';
  @override
  String get mirrorHint =>
      'شغّلي الكاميرا أو أضيفي صورة لكِ، ثم المسي القطع في الأسفل لتجربتها.';
  @override
  String get cameraOn => 'تشغيل الكاميرا';
  @override
  String get cameraOff => 'إيقاف الكاميرا';
  @override
  String get usePhoto => 'استخدمي صورة لكِ';
  @override
  String get takeAllOff => 'إزالة كل القطع';
  @override
  String get addToCloset => 'أضيفيها إلى خزانتي';
  @override
  String get shopPhotoLabel => 'صوّري قطعة في المتجر';
  @override
  String get inShop => 'في المتجر';
  @override
  String shopPieceLabel(Category c) => 'قطعة من المتجر، ${category(c)}';
  @override
  String onMirrorLabel(Category c) =>
      '${category(c)} على المرآة. اسحبي للتحريك.';

  @override
  String get shopIntention => 'تسوّقي بوعي';
  @override
  String get shopIntentionBody =>
      'بعد إضافة خزانتكِ، تظهر هنا القطع القليلة التي تفتح أكبر عدد من '
      'الإطلالات الجديدة.';
  @override
  String get worthBuying => 'يستحقّ الشراء';
  @override
  String get nothingStandsOut => 'لا شيء ناقص. خزانتكِ تغطّي الأساسيات.';
  @override
  String get basedOnOwn => 'بحسب ما تملكين، الأنفع أولًا.';
  @override
  String newOutfits(int n) => _count(
    n,
    one: 'إطلالة جديدة واحدة',
    two: 'إطلالتان جديدتان',
    few: 'إطلالات جديدة',
    many: 'إطلالة جديدة',
  );
  @override
  String get buyFromList => 'اشتري من هذه القائمة واتركي الباقي.';

  @override
  String gapTitle(Gap gap) => switch (gap.kind) {
    GapKind.top => 'قطعة علوية',
    GapKind.bottom => 'قطعة سفلية',
    GapKind.anotherTop => 'قطعة علوية أخرى',
    GapKind.anotherBottom => 'قطعة سفلية أخرى',
    GapKind.neutral => 'قطعة بلون محايد',
    GapKind.outer => 'طبقة خارجية',
    GapKind.warmCoat => 'معطف دافئ',
    GapKind.lightJacket => 'سترة خفيفة',
    GapKind.dressy => 'قطعة أنيقة للمناسبات',
    GapKind.shoes => 'حذاء',
    GapKind.bag => 'حقيبة',
  };

  @override
  String gapReason(Gap gap) => switch (gap.kind) {
    GapKind.top =>
      gap.bottoms == 0
          ? 'الإطلالة تبدأ بقطعة علوية وقطعة سفلية، أو بفستان.'
          : 'تتناسق مع القطع السفلية التي تملكينها.',
    GapKind.bottom =>
      gap.tops == 0
          ? 'الإطلالة تبدأ بقطعة علوية وقطعة سفلية، أو بفستان.'
          : 'تتناسق مع القطع العلوية التي تملكينها.',
    GapKind.anotherBottom =>
      'لديكِ قطع علوية أكثر من السفلية. قطعة سفلية إضافية تتناسق مع كل '
          'قطعة علوية.',
    GapKind.anotherTop =>
      'لديكِ قطع سفلية أكثر من العلوية. قطعة علوية إضافية تتناسق مع كل '
          'قطعة سفلية.',
    GapKind.neutral =>
      'أغلب ما تملكين ملوّن. الأسود أو الأبيض أو الرمادي أو البيج يتناسق '
          'مع كل تلك القطع.',
    GapKind.outer => 'لا شيء ترتدينه فوق ملابسكِ حين يبرد الجو أو تمطر.',
    GapKind.warmCoat => 'كل طبقاتكِ الخارجية خفيفة، فالأيام الباردة بلا غطاء.',
    GapKind.lightJacket =>
      'كل طبقاتكِ الخارجية ثقيلة، فلا شيء للأيام المعتدلة.',
    GapKind.dressy => 'لا شيء في خزانتكِ أنيق كفاية لحفلة أو موعد.',
    GapKind.shoes => 'لا أحذية في خزانتكِ بعد.',
    GapKind.bag => 'لا حقيبة في خزانتكِ بعد لتكتمل الإطلالة.',
  };

  @override
  String get yourName => 'اسمكِ';
  @override
  String get cancel => 'إلغاء';
  @override
  String get save => 'حفظ';
  @override
  String get yourStyle => 'أسلوبكِ';
  @override
  String get changeName => 'تغيير الاسم';
  @override
  String get outfitsYouLove => 'إطلالات تحبّينها';
  @override
  String get outfitsYouLoveBody =>
      'أضيفي حتى ثلاث صور لإطلالات تريدين المزيد منها. ألوانها توجّه '
      'الاقتراحات.';
  @override
  String get wordsForStyle => 'كلمات تصف أسلوبكِ';
  @override
  String get styleGuide => 'دليل التصميم';
  @override
  String get removePhoto => 'إزالة الصورة';
  @override
  String get addPhoto => 'إضافة صورة';
  @override
  String get language => 'اللغة';

  @override
  String get cycleTitle => 'تنسيق يراعي الدورة';
  @override
  String get cycleIntro =>
      'اختياري. تميل الاقتراحات قليلًا بحسب موقعكِ من الدورة: أفتح وأكثر '
      'إشراقًا في أسابيع، والراحة أولًا في أخرى.';
  @override
  String get lastPeriod => 'بداية آخر دورة';
  @override
  String get notSet => 'غير محدّد';
  @override
  String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';
  @override
  String get chooseDate => 'اختاري التاريخ';
  @override
  String get today => 'اليوم';
  @override
  String get cycleLength => 'طول الدورة';
  @override
  String get shorter => 'أقصر';
  @override
  String get longer => 'أطول';
  @override
  String days(int n) => '$n يومًا';
  @override
  String cycleEstimate(CyclePhase phase, int day) =>
      'تقدير: مرحلة ${_phase(phase)}، اليوم $day. الإطلالات '
      '${_leaning(phase)}.';
  @override
  String get cycleDisclaimer =>
      'تقدير بحسب التقويم لأغراض التنسيق فقط، وليس نصيحة صحية أو متعلّقة '
      'بالخصوبة. هذه التواريخ تبقى على هذا الهاتف، وإيقاف الخاصية يمحوها.';

  // ---- اليوم: بطاقة الطقس واختيار الصباح ----
  @override
  String bandLabel(Band band) => switch (band) {
    Band.freezing => 'يوم المعطف الثقيل',
    Band.cold => 'يوم الطبقات',
    Band.mild => 'يوم السترة الخفيفة',
    Band.warm => 'يوم الطبقة الواحدة',
    Band.hot => 'يوم الملابس الخفيفة',
  };

  @override
  String conditions(Weather w) => [
    w.rain
        ? 'ممطر'
        : w.windy
        ? 'رياح'
        : 'جاف',
    if (w.place != null) 'القاهرة',
  ].join(' · ');

  @override
  String get morningPick => 'اختيار هذا الصباح';
  @override
  String pickFor(Occasion o) => switch (o) {
    Occasion.work => 'للعمل',
    Occasion.date => 'لموعد',
    Occasion.party => 'لحفلة',
    Occasion.restaurant => 'لعشاء في الخارج',
    Occasion.casual => 'لنزهة',
    Occasion.home => 'ليوم في البيت',
  };
  @override
  String get seeOnMe => 'أريني إيّاها عليّ';

  @override
  String briefTitle(MorningBrief b) {
    final extra = b.day.rain ? ' وممطر' : '';
    return '${b.day.feelsLike.round()}°$extra · ${bandLabel(b.day.band)}';
  }

  @override
  String briefBody(MorningBrief b) {
    final o = b.outfit;
    final look = o == null
        ? ''
        : '${pickFor(b.occasion)}: '
              '${[for (final p in o.pieces) pieceName(p)].join('، ')}.';
    return [
      look,
      for (final a in b.alerts) alert(a, b.change),
    ].where((s) => s.isNotEmpty).join(' ');
  }

  @override
  String alert(BriefAlert a, int change) => switch (a) {
    BriefAlert.umbrella => 'خذي مظلّة.',
    BriefAlert.coat => 'يوم المعطف الثقيل.',
    BriefAlert.noOuter => 'لا توجد في خزانتكِ طبقة خارجية لهذا الطقس.',
    BriefAlert.muchColder => 'أبرد من أمس بـ${change.abs()}°.',
    BriefAlert.muchWarmer => 'أدفأ من أمس بـ${change.abs()}°.',
  };

  /// Colour words as (masculine, feminine).
  static const _colours = <ColourName, (String, String)>{
    ColourName.black: ('أسود', 'سوداء'),
    ColourName.white: ('أبيض', 'بيضاء'),
    ColourName.grey: ('رمادي', 'رمادية'),
    ColourName.cream: ('كريمي', 'كريمية'),
    ColourName.beige: ('بيج', 'بيج'),
    ColourName.brown: ('بنّي', 'بنّية'),
    ColourName.red: ('أحمر', 'حمراء'),
    ColourName.orange: ('برتقالي', 'برتقالية'),
    ColourName.yellow: ('أصفر', 'صفراء'),
    ColourName.green: ('أخضر', 'خضراء'),
    ColourName.teal: ('فيروزي', 'فيروزية'),
    ColourName.blue: ('أزرق', 'زرقاء'),
    ColourName.navy: ('كحلي', 'كحلية'),
    ColourName.purple: ('بنفسجي', 'بنفسجية'),
    ColourName.pink: ('وردي', 'وردية'),
  };

  @override
  String pieceName(ClosetItem item) {
    final (masc, fem) = _colours[colourName(item.color)]!;
    return switch (item.category) {
      Category.top => 'قطعة علوية $fem',
      Category.dress => 'فستان $masc',
      Category.outerwear =>
        item.warmth == Warmth.warm ? 'معطف $masc' : 'سترة $fem',
      Category.bottom => 'قطعة سفلية $fem',
      Category.shoes => 'حذاء $masc',
      Category.bag => 'حقيبة $fem',
      Category.accessory => 'إكسسوار $masc',
    };
  }

  @override
  String colour(ColourName c) => _colours[c]!.$1;

  @override
  String get coverageQ => 'للسفر: هل تغطّي؟';
  @override
  String coverage(Coverage c) => switch (c) {
    Coverage.open => 'تُظهر الكتفين أو الركبتين',
    Coverage.covered => 'تغطّي الكتفين والركبتين',
  };

  @override
  String get stepBack => 'ارجعي قليلًا حتى يظهر كتفاكِ ووركاكِ.';
  @override
  String get following => 'تتبعكِ';
  @override
  String get flipCamera => 'بدّلي الكاميرا';
  @override
  String get freeze => 'ثبّتي هذه الإطلالة';

  // ---- السفر ----
  @override
  String get tripsTitle => 'السفر';
  @override
  String get tripsEmpty => 'مسافرة؟';
  @override
  String get tripsEmptyBody =>
      'قولي إلى أين ومتى، ونجهّز حقيبتكِ من خزانتكِ: بحسب الطقس هناك، وما '
      'ستفعلينه، وعادات اللباس في البلد.';
  @override
  String get planTrip => 'خطّطي لرحلة';
  @override
  String get whereTo => 'إلى أين؟';
  @override
  String get cityHint => 'مدينة أو بلدة';
  @override
  String get noPlaces => 'لم نجد مكانًا بهذا الاسم.';
  @override
  String get searchFailed => 'تعذّر البحث الآن. تحقّقي من الاتصال.';
  @override
  String get whenQ => 'متى؟';
  @override
  String get pickDates => 'اختاري التواريخ';
  @override
  String dateRange(DateTime a, DateTime b) => a.month == b.month
      ? '${a.day}–${b.day} ${_months[a.month - 1]}'
      : '${shortDate(a)} – ${shortDate(b)}';
  @override
  String get whatFor => 'ماذا ستفعلين هناك؟';
  @override
  String tripActivity(TripActivity a) => switch (a) {
    TripActivity.sights => 'سياحة',
    TripActivity.work => 'عمل',
    TripActivity.beach => 'شاطئ',
    TripActivity.outdoors => 'طبيعة ومشي',
    TripActivity.family => 'زيارة الأهل',
    TripActivity.dinner => 'عشاء في الخارج',
    TripActivity.party => 'حفلة',
  };
  @override
  String get whichBag => 'أيّ حقيبة؟';
  @override
  String luggage(Luggage l) => switch (l) {
    Luggage.carryOn => 'حقيبة مقصورة',
    Luggage.checked => 'حقيبة شحن',
  };
  @override
  String get packMyBag => 'جهّزي حقيبتي';
  @override
  String get fetchingWeather => 'نبحث عن الطقس هناك';
  @override
  String get weatherFailed => 'تعذّر الوصول إلى الطقس هناك، فلم نجهّز شيئًا بعد.';
  @override
  String get retry => 'حاولي مجدّدًا';
  @override
  String get typicalNote =>
      'الموعد أبعد من أن تصله التوقّعات. هكذا كان الطقس في هذه الأيام من '
      'العام الماضي.';
  @override
  String get suitcase => 'حقيبتكِ';
  @override
  String bagFill(int percent, Luggage l) =>
      '${luggage(l)} · ممتلئة بنحو $percent%';
  @override
  String get wearOnWay => 'ارتديها في الطريق';
  @override
  String wornTimes(int n) => '×$n';
  @override
  String get alsoPack => 'ضعي أيضًا';
  @override
  String extra(Extra e, int n) => switch (e) {
    Extra.underwear => _count(
      n,
      one: 'طقم ملابس داخلية',
      two: 'طقمان من الملابس الداخلية',
      few: 'أطقم ملابس داخلية',
      many: 'طقم ملابس داخلية',
    ),
    Extra.socks => _count(
      n,
      one: 'زوج جوارب',
      two: 'زوجان من الجوارب',
      few: 'أزواج جوارب',
      many: 'زوج جوارب',
    ),
    Extra.sleepwear => n == 1 ? 'ملابس نوم' : 'طقمان من ملابس النوم',
    Extra.umbrella => 'مظلّة صغيرة',
    Extra.swimwear => n == 1 ? 'ملابس سباحة' : 'طقمان من ملابس السباحة',
    Extra.beachCoverUp => 'غطاء خفيف للطريق إلى الشاطئ',
    Extra.sunHat => 'قبّعة شمس',
    Extra.sunglasses => 'نظّارة شمسية',
    Extra.warmAccessories => 'قبّعة ووشاح وقفّازان',
    Extra.thermalLayer => n == 1 ? 'طبقة حرارية داخلية' : 'طبقتان حراريتان',
    Extra.headscarf => 'وشاح خفيف لتغطية الشعر',
    Extra.modestLayer => 'طبقة خفيفة بأكمام طويلة لتغطية الكتفين والركبتين',
    Extra.slipOnShoes => 'حذاء سهل الخلع وجوارب سليمة',
    Extra.walkingShoes => 'حذاء مريح للمشي',
  };

  @override
  String get customsTitle => 'كيف يلبس الناس هناك';
  @override
  List<String> cultureNotes(Culture c) => [
    switch (c.norm) {
      DressNorm.relaxed => 'البسي كما في بلدكِ، وجهّزي للطقس.',
      DressNorm.sites =>
        'اللباس اليومي مريح. الكنائس والمساجد والمعابد تتوقّع تغطية '
            'الكتفين والركبتين.',
      DressNorm.modest => 'تغطية الكتفين والركبتين هي المعتاد في الأماكن العامة.',
      DressNorm.covered =>
        'المعتاد ملابس واسعة بأكمام طويلة وأطراف تصل إلى الكاحل.',
    },
    switch (c.headscarf) {
      Headscarf.no => '',
      Headscarf.atSites =>
        'احملي وشاحًا: تغطية الشعر مطلوبة في المساجد وبعض المزارات.',
      Headscarf.always => 'غطاء الرأس مطلوب من النساء في الأماكن العامة.',
    },
    if (c.swimwearAtBeachOnly)
      'ملابس السباحة للشاطئ أو المسبح فقط؛ غطّي نفسكِ في الطريق.',
    if (c.shoesOff) 'تُخلع الأحذية في المعابد وفي كثير من البيوت.',
  ].where((s) => s.isNotEmpty).toList();
  @override
  String get customsDisclaimer =>
      'إرشاد عام فقط. العادات تختلف من مكان إلى آخر وتتغيّر، فتحقّقي قبل '
      'السفر.';
  @override
  String shortfall(Shortfall s, int n) => switch (s) {
    Shortfall.noOuter =>
      '${_dayCount(n)} بحاجة إلى طبقة خارجية ولا توجد واحدة في خزانتكِ.',
    Shortfall.noWarmOuter =>
      '${_dayCount(n)} شديدة البرودة ولا معطف دافئ في خزانتكِ.',
    Shortfall.notCovering =>
      '${pieces(n)} في الحقيبة تُظهر الكتفين أو الركبتين. ضعي فوقها طبقة.',
    Shortfall.coverageUnknown =>
      'تأكّدي أنّ ${pieces(n)} في الحقيبة تغطّي الكتفين والركبتين. '
          'وسّميها في خزانتكِ ليصير التجهيز أدقّ.',
    Shortfall.daysWithoutOutfit =>
      '${_dayCount(n)} لم نجد لها إطلالة من خزانتكِ.',
    Shortfall.overCapacity =>
      'هذا أكثر ممّا تسعه الحقيبة. ارتدي أثقل القطع في الطريق، أو خذي '
          'حقيبة أكبر.',
  };

  static String _dayCount(int n) => _count(
    n,
    one: 'يوم واحد',
    two: 'يومان',
    few: 'أيام',
    many: 'يومًا',
  );

  @override
  String get dayByDay => 'يومًا بيوم';
  @override
  String get evening => 'المساء';
  @override
  String get noLookForDay => 'لا شيء في خزانتكِ يناسب هذا اليوم.';
  @override
  String get removeTrip => 'إزالة هذه الرحلة';
  @override
  String washNote(int n) => n == 1
      ? 'محسوبة على غسلة واحدة خلال الرحلة.'
      : 'محسوبة على $n غسلات خلال الرحلة.';
  @override
  String packedCount(int done, int total) => '$done من $total في الحقيبة';
  @override
  String dayTemp(DayForecast d) => '${d.high.round()}° / ${d.low.round()}°';

  // ---- التسوّق ----
  @override
  String get checkPiece => 'افحصي القطعة قبل الشراء';
  @override
  String get checkPieceBody =>
      'في متجر؟ صوّري القطعة. سترين ما يناسبها في خزانتكِ، وهل تملكين '
      'شبيهتها.';
  @override
  String verdict(Verdict v) => switch (v) {
    Verdict.buy => 'تستحقّ الشراء',
    Verdict.maybe => 'فكّري فيها',
    Verdict.skip => 'اتركيها',
  };
  @override
  List<String> verdictReasons(ShopCheck c, ClosetItem piece) {
    final n = c.count;
    return [
      if (c.fills != null) 'تسدّ نقصًا في خزانتكِ.',
      if (c.similar.isNotEmpty)
        c.similar.length == 1
            ? 'تملكين قطعة تشبهها كثيرًا.'
            : 'تملكين ${pieces(c.similar.length)} تشبهها كثيرًا.',
      if (piece.category == Category.dress)
        n == 0
            ? 'الفستان إطلالة كاملة وحده.'
            : 'الفستان إطلالة كاملة وحده، و${pieces(n)} عندكِ تكمّله.'
      else if (n == 0)
        'لا شيء في خزانتكِ يناسبها بعد.'
      else if (c.countsAsOutfits)
        'تصنع ${newOutfits(n)}.'
      else
        'تناسب ${pieces(n)} تملكينها.',
    ];
  }

  @override
  String get goesWithTitle => 'تناسب';
  @override
  String get similarTitle => 'تملكين بالفعل';
  @override
  String get tryItOn => 'جرّبيها';
  @override
  String get iBoughtIt => 'اشتريتها';
  @override
  String get notBuying => 'لن أشتريها';

  // ---- رسالة الصباح ----
  @override
  String get morningTitle => 'رسالة إطلالة الصباح';
  @override
  String get morningIntro =>
      'إشعار كل صباح بالطقس وإطلالة واحدة من خزانتكِ. يتعلّم أيام عملكِ ممّا '
      'ترتدينه.';
  @override
  String get morningTime => 'الوقت';
  @override
  String get workdaysLabel => 'أيام العمل';
  @override
  String weekdayShort(int weekday) => _weekdays[weekday - 1];
  @override
  String get morningPhoneOnly =>
      'الإشعارات يرسلها تطبيق الهاتف. هنا يظهر اختيار الصباح أعلى صفحة اليوم.';
  @override
  String get morningDenied => 'الإشعارات مغلقة لهذا التطبيق في إعدادات الهاتف.';

  @override
  String mood(Mood m) => switch (m) {
    Mood.cozy => 'دافئة',
    Mood.bold => 'جريئة',
    Mood.soft => 'ناعمة',
    Mood.powerful => 'قويّة',
    Mood.playful => 'مرحة',
    Mood.calm => 'هادئة',
    Mood.romantic => 'رومانسية',
    Mood.lowEffort => 'بلا مجهود',
  };

  @override
  String occasion(Occasion o) => switch (o) {
    Occasion.work => 'العمل',
    Occasion.date => 'موعد',
    Occasion.party => 'حفلة',
    Occasion.restaurant => 'مطعم',
    Occasion.casual => 'نزهة',
    Occasion.home => 'البيت',
  };

  @override
  String palette(PaletteChoice p) => switch (p) {
    PaletteChoice.warmNeutrals => 'محايد دافئ',
    PaletteChoice.coolTones => 'ألوان باردة',
    PaletteChoice.darks => 'داكنة',
    PaletteChoice.pastels => 'باستيل',
    PaletteChoice.brights => 'زاهية',
  };

  @override
  String category(Category c) => switch (c) {
    Category.top => 'قطعة علوية',
    Category.dress => 'فستان',
    Category.outerwear => 'معطف أو سترة',
    Category.bottom => 'قطعة سفلية',
    Category.shoes => 'حذاء',
    Category.bag => 'حقيبة',
    Category.accessory => 'إكسسوار',
  };

  @override
  String warmth(Warmth w) => switch (w) {
    Warmth.light => 'خفيفة',
    Warmth.medium => 'متوسطة',
    Warmth.warm => 'دافئة',
  };

  @override
  String formality(Formality f) => switch (f) {
    Formality.casual => 'يومية',
    Formality.smart => 'مرتّبة',
    Formality.dressy => 'أنيقة',
  };

  @override
  String styleTag(StyleTag t) => switch (t) {
    StyleTag.minimal => 'بسيط',
    StyleTag.feminine => 'أنثوي',
    StyleTag.street => 'عصري',
    StyleTag.classic => 'كلاسيكي',
  };
}

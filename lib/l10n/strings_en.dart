part of 'strings.dart';

class SEn extends S {
  const SEn();

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  String get tabToday => 'Today';
  @override
  String get tabCloset => 'Closet';
  @override
  String get tabMirror => 'Mirror';
  @override
  String get tabTrips => 'Trips';
  @override
  String get tabShop => 'Shop';

  @override
  String get tagline => 'Your closet, styled for your day.';
  @override
  String get askName => 'What should we call you?';
  @override
  String get firstNameHint => 'First name';
  @override
  String get openWardrobe => 'Open my wardrobe';

  @override
  String greeting(DateTime now, String name) {
    final hello = now.hour < 5
        ? 'Still up'
        : now.hour < 12
        ? 'Good morning'
        : now.hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    return name.isEmpty ? hello : '$hello, $name';
  }

  @override
  String dateLine(DateTime now) =>
      '${_weekdays[now.weekday - 1]} ${now.day} ${_months[now.month - 1]}';
  @override
  String weatherLine(Weather weather, {Mood? mood}) =>
      weather.describe(mood: mood);
  @override
  String get weatherUnavailable => 'weather unavailable';
  @override
  String get yourProfile => 'Your profile';
  @override
  String get qFeel => 'How do you want to feel?';
  @override
  String get qWhere => 'Where are you going?';
  @override
  String get qColour => 'A colour direction?';
  @override
  String get optional => 'Optional';
  @override
  String get getMeDressed => 'Get me dressed';
  @override
  String get threeTaps => 'Three quick taps and you\'re dressed.';
  @override
  String get oneMoreTap => 'One more tap.';
  @override
  String get outfitHere => 'Your outfit will hang here';
  @override
  String get outfitHereBody =>
      'Add a few pieces from your closet and today\'s look gets built from '
      'what you own.';
  @override
  String get addFirstPieces => 'Add your first pieces';
  @override
  String get todaysLookNoted => 'Today\'s look. Noted for next time.';
  @override
  String get wearingToday => 'Wearing it today';
  @override
  String get changedMind => 'Changed my mind';
  @override
  String get almostThere => 'Almost there';
  @override
  String get almostThereBody =>
      'An outfit needs a dress, or a top and a bottom. Add those and '
      'today\'s look appears here.';
  @override
  String get openCloset => 'Open your closet';
  @override
  String get wearingThis => 'Wearing this';
  @override
  String get showAnother => 'Show another';
  @override
  String get change => 'Change';
  @override
  String phaseLine(CyclePhase phase) =>
      '${phase.label} phase · ${phase.leaning}';
  @override
  String stylingLine(engine.Outfit outfit, engine.OutfitRequest request) =>
      engine.stylingLine(outfit, request);

  @override
  String get secTops => 'Tops and dresses';
  @override
  String get secOuter => 'Outerwear';
  @override
  String get secBottoms => 'Bottoms';
  @override
  String get secShoesBags => 'Shoes, bags and accessories';
  @override
  String get yourWardrobe => 'Your wardrobe';
  @override
  String pieces(int n) => n == 1 ? '1 piece' : '$n pieces';
  @override
  String get closetEmptyHint =>
      'Add a few tops, a bottom, shoes and a layer, and the styling starts.';
  @override
  String get addPiece => 'Add a piece';
  @override
  String pieceSummary(ClosetItem item) =>
      '${item.category.label}, ${item.warmth.label}, ${item.formality.label}';
  @override
  String get removeFromCloset => 'Remove from closet';
  @override
  String get takePhoto => 'Take a photo';
  @override
  String get choosePhotos => 'Choose from your photos';
  @override
  String get photoUnreadable => 'That photo couldn\'t be read. Try another.';
  @override
  String get newPiece => 'New piece';
  @override
  String get colourPicked => 'Colour picked up from the photo';
  @override
  String get backgroundRemoved => 'Background removed';
  @override
  String get whatIsIt => 'What is it?';
  @override
  String get howWarm => 'How warm is it?';
  @override
  String get howDressy => 'How dressy is it?';
  @override
  String get pickWhat => 'Pick what it is';
  @override
  String get hangItUp => 'Hang it up';
  @override
  String get cuttingOut => 'Cutting your piece out of the photo';
  @override
  String foundPieces(int n) => 'This photo has $n pieces';
  @override
  String get addSeparately => 'Add each one separately';
  @override
  String get keepAsOne => 'Keep as one piece';
  @override
  String pieceOf(int i, int n) => 'Piece $i of $n';
  @override
  String hungUp(String summary) => 'Hung up: $summary. Tap it to change.';
  @override
  String hungUpMany(int n) => '$n pieces hung up. Tap one to change it.';
  @override
  String get useSample => 'Use a sample photo';
  @override
  String get dropHint => 'Or drag a photo onto this window, or paste one.';

  @override
  String get noCamera => 'No camera was found on this device.';
  @override
  String get cameraFailed =>
      'The camera couldn\'t be opened. Check camera access in Settings.';
  @override
  String get mirrorHint =>
      'Turn on the camera or add a photo of yourself, then tap pieces below '
      'to try them on.';
  @override
  String get cameraOn => 'Turn on the camera';
  @override
  String get cameraOff => 'Turn off the camera';
  @override
  String get usePhoto => 'Use a photo of yourself';
  @override
  String get takeAllOff => 'Take everything off';
  @override
  String get addToCloset => 'Add to my closet';
  @override
  String get shopPhotoLabel => 'Photograph a piece in a shop';
  @override
  String get inShop => 'In a shop';
  @override
  String shopPieceLabel(Category c) => 'Shop piece, ${c.label}';
  @override
  String onMirrorLabel(Category c) => '${c.label} on the mirror. Drag to move.';

  @override
  String get shopIntention => 'Shop with intention';
  @override
  String get shopIntentionBody =>
      'Once your closet is in, this lists the few pieces that would unlock '
      'the most new outfits.';
  @override
  String get worthBuying => 'Worth buying';
  @override
  String get nothingStandsOut =>
      'Nothing stands out. Your closet covers the basics.';
  @override
  String get basedOnOwn => 'Based on what you own, most useful first.';
  @override
  String newOutfits(int n) => n == 1 ? '1 new outfit' : '$n new outfits';
  @override
  String get buyFromList => 'Buy from this list and skip the rest.';
  @override
  String gapTitle(Gap gap) => gap.title;
  @override
  String gapReason(Gap gap) => gap.reason;

  @override
  String get yourName => 'Your name';
  @override
  String get cancel => 'Cancel';
  @override
  String get save => 'Save';
  @override
  String get yourStyle => 'Your style';
  @override
  String get changeName => 'Change name';
  @override
  String get outfitsYouLove => 'Outfits you love';
  @override
  String get outfitsYouLoveBody =>
      'Add up to three photos of looks you\'d like more of. Their colours '
      'steer what gets suggested.';
  @override
  String get wordsForStyle => 'Words for your style';
  @override
  String get styleGuide => 'Style guide';
  @override
  String get removePhoto => 'Remove photo';
  @override
  String get addPhoto => 'Add a photo';
  @override
  String get language => 'Language';

  @override
  String get cycleTitle => 'Cycle-aware styling';
  @override
  String get cycleIntro =>
      'Optional. Suggestions lean a little with where you are in your '
      'cycle: lighter and brighter in some weeks, comfort first in others.';
  @override
  String get lastPeriod => 'Last period started';
  @override
  String get notSet => 'Not set';
  @override
  String shortDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1].substring(0, 3)}';
  @override
  String get chooseDate => 'Choose date';
  @override
  String get today => 'Today';
  @override
  String get cycleLength => 'Cycle length';
  @override
  String get shorter => 'Shorter';
  @override
  String get longer => 'Longer';
  @override
  String days(int n) => '$n days';
  @override
  String cycleEstimate(CyclePhase phase, int day) =>
      'Estimated: ${phase.label} phase, day $day. Outfits are '
      '${phase.leaning}.';
  @override
  String get cycleDisclaimer =>
      'A calendar estimate for styling only, not health or fertility '
      'advice. These dates stay on this phone, and turning this off erases '
      'them.';

  // ---- Today: weather card and morning pick ----
  @override
  String bandLabel(Band band) {
    final l = band.dayLabel;
    return l[0].toUpperCase() + l.substring(1);
  }

  @override
  String conditions(Weather w) => [
    w.rain
        ? 'Rainy'
        : w.windy
        ? 'Windy'
        : 'Dry',
    if (w.place != null) w.place!,
  ].join(' · ');

  @override
  String get morningPick => 'This morning\'s pick';
  @override
  String pickFor(Occasion o) => switch (o) {
    Occasion.work => 'for work',
    Occasion.date => 'for a date',
    Occasion.party => 'for a party',
    Occasion.restaurant => 'for dinner out',
    Occasion.casual => 'for a day out',
    Occasion.home => 'for a day at home',
  };
  @override
  String get seeOnMe => 'See it on me';

  @override
  String briefTitle(MorningBrief b) {
    final extra = b.day.rain ? ' and rainy' : '';
    return '${b.day.feelsLike.round()}°$extra · ${b.day.band.dayLabel}';
  }

  @override
  String briefBody(MorningBrief b) {
    final o = b.outfit;
    final look = o == null
        ? ''
        : '${_cap(pickFor(b.occasion))}: '
              '${[for (final p in o.pieces) pieceName(p)].join(', ')}.';
    return [
      look,
      for (final a in b.alerts) alert(a, b.change),
    ].where((s) => s.isNotEmpty).join(' ');
  }

  static String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @override
  String alert(BriefAlert a, int change) => switch (a) {
    BriefAlert.umbrella => 'Take an umbrella.',
    BriefAlert.coat => 'It\'s a heavy-coat day.',
    BriefAlert.noOuter => 'No outer layer in your closet for this weather.',
    BriefAlert.muchColder => '${change.abs()}° colder than yesterday.',
    BriefAlert.muchWarmer => '${change.abs()}° warmer than yesterday.',
  };

  @override
  String pieceName(ClosetItem item) {
    final what = switch (item.category) {
      Category.top => 'top',
      Category.dress => 'dress',
      Category.outerwear => item.warmth == Warmth.warm ? 'coat' : 'jacket',
      Category.bottom => 'bottoms',
      Category.shoes => 'shoes',
      Category.bag => 'bag',
      Category.accessory => 'accessory',
    };
    return '${colour(colourName(item.color))} $what';
  }

  @override
  String colour(ColourName c) => c.name;

  @override
  String get coverageQ => 'For trips: does it cover up?';
  @override
  String coverage(Coverage c) => c.label;

  @override
  String get stepBack =>
      'Step back until your shoulders and hips are in view.';
  @override
  String get following => 'Following you';
  @override
  String get flipCamera => 'Switch camera';
  @override
  String get freeze => 'Freeze this look';

  // ---- Trips ----
  @override
  String get tripsTitle => 'Trips';
  @override
  String get tripsEmpty => 'Going somewhere?';
  @override
  String get tripsEmptyBody =>
      'Say where and when, and your suitcase gets packed from your own '
      'closet: for the weather there, what you\'ll be doing, and how '
      'people dress.';
  @override
  String get planTrip => 'Plan a trip';
  @override
  String get whereTo => 'Where to?';
  @override
  String get cityHint => 'City or town';
  @override
  String get noPlaces => 'No place found by that name.';
  @override
  String get searchFailed => 'Couldn\'t search right now. Check your connection.';
  @override
  String get whenQ => 'When?';
  @override
  String get pickDates => 'Choose dates';
  @override
  String dateRange(DateTime a, DateTime b) => a.month == b.month
      ? '${a.day}–${b.day} ${_months[a.month - 1].substring(0, 3)}'
      : '${shortDate(a)} – ${shortDate(b)}';
  @override
  String get whatFor => 'What will you be doing?';
  @override
  String tripActivity(TripActivity a) => switch (a) {
    TripActivity.sights => 'Sightseeing',
    TripActivity.work => 'Work',
    TripActivity.beach => 'Beach',
    TripActivity.outdoors => 'Outdoors',
    TripActivity.family => 'Visiting family',
    TripActivity.dinner => 'Dinners out',
    TripActivity.party => 'A party',
  };
  @override
  String get whichBag => 'Which bag?';
  @override
  String luggage(Luggage l) => switch (l) {
    Luggage.carryOn => 'Cabin bag',
    Luggage.checked => 'Checked suitcase',
  };
  @override
  String get packMyBag => 'Pack my bag';
  @override
  String get fetchingWeather => 'Looking up the weather there';
  @override
  String get weatherFailed =>
      'The weather there couldn\'t be reached, so nothing is packed yet.';
  @override
  String get retry => 'Try again';
  @override
  String get typicalNote =>
      'Too far ahead for a forecast. This is what these dates were like '
      'last year.';
  @override
  String get suitcase => 'Your suitcase';
  @override
  String bagFill(int percent, Luggage l) =>
      '${luggage(l)} · about $percent% full';
  @override
  String get wearOnWay => 'Wear on the way';
  @override
  String wornTimes(int n) => '×$n';
  @override
  String get alsoPack => 'Also pack';
  @override
  String extra(Extra e, int n) {
    String many(String one, String more) => n == 1 ? one : '$n $more';
    return switch (e) {
      Extra.underwear => '$n sets of underwear',
      Extra.socks => many('1 pair of socks', 'pairs of socks'),
      Extra.sleepwear => many('Sleepwear', 'sets of sleepwear'),
      Extra.umbrella => 'A small umbrella',
      Extra.swimwear => many('Swimwear', 'swimsuits'),
      Extra.beachCoverUp => 'A cover-up for the walk to the beach',
      Extra.sunHat => 'A sun hat',
      Extra.sunglasses => 'Sunglasses',
      Extra.warmAccessories => 'Hat, scarf and gloves',
      Extra.thermalLayer => many('A thermal base layer', 'thermal base layers'),
      Extra.headscarf => 'A light scarf to cover your hair',
      Extra.modestLayer =>
        'A light long-sleeved layer to cover shoulders and knees',
      Extra.slipOnShoes => 'Slip-on shoes and socks without holes',
      Extra.walkingShoes => 'Comfortable walking shoes',
    };
  }

  @override
  String get customsTitle => 'How people dress there';
  @override
  List<String> cultureNotes(Culture c) => [
    switch (c.norm) {
      DressNorm.relaxed => 'Dress as you would at home; pack for the weather.',
      DressNorm.sites =>
        'Everyday dress is relaxed. Churches, mosques and temples expect '
            'covered shoulders and knees.',
      DressNorm.modest =>
        'Covered shoulders and knees are the norm in public.',
      DressNorm.covered =>
        'Loose clothes with long sleeves and full-length hems are the norm.',
    },
    switch (c.headscarf) {
      Headscarf.no => '',
      Headscarf.atSites =>
        'Carry a scarf: covering your hair is asked for in mosques and '
            'some shrines.',
      Headscarf.always => 'A headscarf is required for women in public.',
    },
    if (c.swimwearAtBeachOnly)
      'Swimwear is for the beach or pool only; cover up on the way.',
    if (c.shoesOff)
      'Shoes come off at temples and in many homes.',
  ].where((s) => s.isNotEmpty).toList();
  @override
  String get customsDisclaimer =>
      'General guidance only. Customs differ from place to place and '
      'change, so check before you go.';
  @override
  String shortfall(Shortfall s, int n) => switch (s) {
    Shortfall.noOuter =>
      n == 1
          ? '1 day needs an outer layer and your closet has none.'
          : '$n days need an outer layer and your closet has none.',
    Shortfall.noWarmOuter =>
      n == 1
          ? '1 freezing day and no warm coat in your closet.'
          : '$n freezing days and no warm coat in your closet.',
    Shortfall.notCovering =>
      n == 1
          ? '1 packed piece shows shoulders or knees. Layer over it.'
          : '$n packed pieces show shoulders or knees. Layer over them.',
    Shortfall.coverageUnknown =>
      n == 1
          ? 'Check that 1 packed piece covers shoulders and knees. Tag it '
                'in your closet and the packing gets smarter.'
          : 'Check that $n packed pieces cover shoulders and knees. Tag '
                'them in your closet and the packing gets smarter.',
    Shortfall.daysWithoutOutfit =>
      n == 1
          ? '1 day couldn\'t be dressed from your closet.'
          : '$n days couldn\'t be dressed from your closet.',
    Shortfall.overCapacity =>
      'This is more than the bag holds. Wear the bulkiest pieces on the '
          'way, or take a bigger bag.',
  };
  @override
  String get dayByDay => 'Day by day';
  @override
  String get evening => 'Evening';
  @override
  String get noLookForDay => 'Nothing in your closet works for this day.';
  @override
  String get removeTrip => 'Remove this trip';
  @override
  String washNote(int n) => n == 1
      ? 'Counts on one wash during the trip.'
      : 'Counts on $n washes during the trip.';
  @override
  String packedCount(int done, int total) => '$done of $total packed';
  @override
  String dayTemp(DayForecast d) => '${d.high.round()}° / ${d.low.round()}°';

  // ---- Shop ----
  @override
  String get checkPiece => 'Check a piece before you buy';
  @override
  String get checkPieceBody =>
      'In a shop? Photograph the piece. You\'ll see what it goes with in '
      'your closet and whether you already own its twin.';
  @override
  String verdict(Verdict v) => switch (v) {
    Verdict.buy => 'Worth buying',
    Verdict.maybe => 'Think about it',
    Verdict.skip => 'Leave it',
  };
  @override
  List<String> verdictReasons(ShopCheck c, ClosetItem piece) {
    final n = c.count;
    return [
      if (c.fills != null)
        'It fills a gap in your closet.',
      if (c.similar.isNotEmpty)
        c.similar.length == 1
            ? 'You own one piece very like it.'
            : 'You already own ${c.similar.length} pieces very like it.',
      if (piece.category == Category.dress)
        n == 0
            ? 'A dress is an outfit by itself.'
            : 'A dress is an outfit by itself, and $n of your pieces '
                  'finish it.'
      else if (n == 0)
        'Nothing in your closet goes with it yet.'
      else if (c.countsAsOutfits)
        n == 1 ? 'It makes 1 new outfit.' : 'It makes $n new outfits.'
      else
        n == 1
            ? 'It goes with 1 piece you own.'
            : 'It goes with $n pieces you own.',
    ];
  }

  @override
  String get goesWithTitle => 'Goes with';
  @override
  String get similarTitle => 'You already own';
  @override
  String get tryItOn => 'Try it on';
  @override
  String get iBoughtIt => 'I bought it';
  @override
  String get notBuying => 'Not buying';

  // ---- Morning message ----
  @override
  String get morningTitle => 'Morning outfit message';
  @override
  String get morningIntro =>
      'A notification each morning with the weather and one outfit from '
      'your closet. It learns which days are workdays from what you wear.';
  @override
  String get morningTime => 'Time';
  @override
  String get workdaysLabel => 'Work days';
  @override
  String weekdayShort(int weekday) => _weekdays[weekday - 1].substring(0, 3);
  @override
  String get morningPhoneOnly =>
      'Notifications are sent by the phone app. Here, the morning pick '
      'shows at the top of Today.';
  @override
  String get morningDenied =>
      'Notifications are turned off for this app in the phone\'s settings.';

  @override
  String mood(Mood m) => m.label;
  @override
  String occasion(Occasion o) => o.label;
  @override
  String palette(PaletteChoice p) => p.label;
  @override
  String category(Category c) => c.label;
  @override
  String warmth(Warmth w) => w.label;
  @override
  String formality(Formality f) => f.label;
  @override
  String styleTag(StyleTag t) => t.label;
}

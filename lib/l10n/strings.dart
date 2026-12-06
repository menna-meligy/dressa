import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/widgets.dart';

import '../closet/closet_item.dart';
import '../engine/colour_name.dart';
import '../engine/cycle.dart';
import '../engine/morning_brief.dart';
import '../engine/shop_check.dart';
import '../engine/outfit_engine.dart' as engine;
import '../engine/style_profile.dart';
import '../engine/wishlist.dart';
import '../state/check_in.dart';
import '../theme/mood.dart';
import '../trips/culture.dart';
import '../trips/forecast.dart';
import '../trips/packing.dart';
import '../weather/weather.dart';

part 'strings_ar.dart';
part 'strings_en.dart';

/// Every piece of text the app shows, in one place per language.
///
/// Screens read text with `context.s.someKey`. English lives in
/// `strings_en.dart` and Arabic in `strings_ar.dart`; adding a language
/// means adding one more file that implements this class.
abstract class S {
  const S();

  static S of(BuildContext context) => Localizations.of<S>(context, S)!;

  static const delegate = _SDelegate();
  static const supportedLocales = [Locale('en'), Locale('ar')];

  // Tabs
  String get tabToday;
  String get tabCloset;
  String get tabMirror;
  String get tabTrips;
  String get tabShop;

  // Welcome
  String get tagline;
  String get askName;
  String get firstNameHint;
  String get openWardrobe;

  // Today
  String greeting(DateTime now, String name);
  String dateLine(DateTime now);
  String weatherLine(Weather weather, {Mood? mood});
  String get weatherUnavailable;
  String get yourProfile;
  String get qFeel;
  String get qWhere;
  String get qColour;
  String get optional;
  String get getMeDressed;
  String get threeTaps;
  String get oneMoreTap;
  String get outfitHere;
  String get outfitHereBody;
  String get addFirstPieces;
  String get todaysLookNoted;
  String get wearingToday;
  String get changedMind;
  String get almostThere;
  String get almostThereBody;
  String get openCloset;
  String get wearingThis;
  String get showAnother;
  String get change;
  String phaseLine(CyclePhase phase);
  String stylingLine(engine.Outfit outfit, engine.OutfitRequest request);

  // Closet and adding a piece
  String get secTops;
  String get secOuter;
  String get secBottoms;
  String get secShoesBags;
  String get yourWardrobe;
  String pieces(int n);
  String get closetEmptyHint;
  String get addPiece;
  String pieceSummary(ClosetItem item);
  String get removeFromCloset;
  String get takePhoto;
  String get choosePhotos;
  String get photoUnreadable;
  String get newPiece;
  String get colourPicked;
  String get backgroundRemoved;
  String get whatIsIt;
  String get howWarm;
  String get howDressy;
  String get pickWhat;
  String get hangItUp;
  String get cuttingOut;
  String foundPieces(int n);
  String get addSeparately;
  String get keepAsOne;
  String pieceOf(int i, int n);
  String hungUp(String summary);
  String hungUpMany(int n);
  String get useSample;
  String get dropHint;

  // Mirror
  String get noCamera;
  String get cameraFailed;
  String get mirrorHint;
  String get cameraOn;
  String get cameraOff;
  String get usePhoto;
  String get takeAllOff;
  String get addToCloset;
  String get shopPhotoLabel;
  String get inShop;
  String shopPieceLabel(Category c);
  String onMirrorLabel(Category c);

  // Wishlist
  String get shopIntention;
  String get shopIntentionBody;
  String get worthBuying;
  String get nothingStandsOut;
  String get basedOnOwn;
  String newOutfits(int n);
  String get buyFromList;
  String gapTitle(Gap gap);
  String gapReason(Gap gap);

  // Profile
  String get yourName;
  String get cancel;
  String get save;
  String get yourStyle;
  String get changeName;
  String get outfitsYouLove;
  String get outfitsYouLoveBody;
  String get wordsForStyle;
  String get styleGuide;
  String get removePhoto;
  String get addPhoto;
  String get language;

  // Cycle
  String get cycleTitle;
  String get cycleIntro;
  String get lastPeriod;
  String get notSet;
  String shortDate(DateTime d);
  String get chooseDate;
  String get today;
  String get cycleLength;
  String get shorter;
  String get longer;
  String days(int n);
  String cycleEstimate(CyclePhase phase, int day);
  String get cycleDisclaimer;

  // Today: weather card and morning pick
  String bandLabel(Band band);
  String conditions(Weather weather);
  String get morningPick;
  String pickFor(Occasion o);
  String get seeOnMe;
  String briefTitle(MorningBrief brief);
  String briefBody(MorningBrief brief);
  String alert(BriefAlert a, int change);
  String pieceName(ClosetItem item);
  String colour(ColourName c);

  // Closet: coverage
  String get coverageQ;
  String coverage(Coverage c);

  // Mirror: live tracking
  String get stepBack;
  String get following;
  String get flipCamera;
  String get freeze;

  // Trips
  String get tripsTitle;
  String get tripsEmpty;
  String get tripsEmptyBody;
  String get planTrip;
  String get whereTo;
  String get cityHint;
  String get noPlaces;
  String get searchFailed;
  String get whenQ;
  String get pickDates;
  String dateRange(DateTime start, DateTime end);
  String get whatFor;
  String tripActivity(TripActivity a);
  String get whichBag;
  String luggage(Luggage l);
  String get packMyBag;
  String get fetchingWeather;
  String get weatherFailed;
  String get retry;
  String get typicalNote;
  String get suitcase;
  String bagFill(int percent, Luggage l);
  String get wearOnWay;
  String wornTimes(int n);
  String get alsoPack;
  String extra(Extra e, int count);
  String get customsTitle;
  List<String> cultureNotes(Culture c);
  String get customsDisclaimer;
  String shortfall(Shortfall s, int n);
  String get dayByDay;
  String get evening;
  String get noLookForDay;
  String get removeTrip;
  String washNote(int n);
  String packedCount(int done, int total);
  String dayTemp(DayForecast d);

  // Shop
  String get checkPiece;
  String get checkPieceBody;
  String verdict(Verdict v);
  List<String> verdictReasons(ShopCheck check, ClosetItem piece);
  String get goesWithTitle;
  String get similarTitle;
  String get tryItOn;
  String get iBoughtIt;
  String get notBuying;

  // Morning message settings
  String get morningTitle;
  String get morningIntro;
  String get morningTime;
  String get workdaysLabel;
  String weekdayShort(int weekday);
  String get morningPhoneOnly;
  String get morningDenied;

  // Names of things
  String mood(Mood m);
  String occasion(Occasion o);
  String palette(PaletteChoice p);
  String category(Category c);
  String warmth(Warmth w);
  String formality(Formality f);
  String styleTag(StyleTag t);
}

extension SContext on BuildContext {
  S get s => S.of(this);
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  bool isSupported(Locale locale) =>
      S.supportedLocales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<S> load(Locale locale) => SynchronousFuture<S>(
    locale.languageCode == 'ar' ? const SAr() : const SEn(),
  );

  @override
  bool shouldReload(_SDelegate old) => false;
}

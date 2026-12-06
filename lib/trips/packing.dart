import 'package:flutter/painting.dart';

import '../closet/closet_item.dart';
import '../engine/outfit_engine.dart';
import '../engine/style_profile.dart';
import '../state/check_in.dart';
import '../weather/weather.dart';
import 'culture.dart';
import 'forecast.dart';

/// What she will be doing on the trip. Several can be picked.
enum TripActivity {
  sights(Occasion.casual),
  work(Occasion.work),
  beach(Occasion.casual),
  outdoors(Occasion.casual),
  family(Occasion.casual),
  dinner(Occasion.restaurant, evening: true),
  party(Occasion.party, evening: true);

  const TripActivity(this.occasion, {this.evening = false});

  /// The engine's occasion that sets how dressy the look is.
  final Occasion occasion;

  /// Evening plans get a second look on some days, not a whole day.
  final bool evening;
}

enum Luggage {
  /// A cabin bag: about twenty-two units of clothing.
  carryOn(22),

  /// A checked suitcase: about forty-five.
  checked(45);

  const Luggage(this.capacity);
  final double capacity;
}

/// Things to pack that are not pieces from the closet.
enum Extra {
  underwear,
  socks,
  sleepwear,
  umbrella,
  swimwear,
  beachCoverUp,
  sunHat,
  sunglasses,
  warmAccessories,
  thermalLayer,
  headscarf,
  modestLayer,
  slipOnShoes,
  walkingShoes,
}

/// Something the trip needs that her closet can't supply.
enum Shortfall {
  /// Cold or rainy days and no outer layer at all.
  noOuter,

  /// Freezing days and nothing warm enough to put on top.
  noWarmOuter,

  /// Covering up is the norm and some packed pieces are tagged as open.
  notCovering,

  /// Covering up is the norm and some packed pieces have no tag yet.
  coverageUnknown,

  /// Days that could not be dressed from the closet at all.
  daysWithoutOutfit,

  /// More than the bag holds.
  overCapacity,
}

/// One look on one day of the trip.
class PackedLook {
  const PackedLook({
    required this.activity,
    required this.outfit,
  });

  final TripActivity activity;
  final Outfit outfit;
}

class PackedDay {
  const PackedDay({required this.forecast, this.day, this.evening});

  final DayForecast forecast;

  /// Null when the closet has nothing that works for this day.
  final PackedLook? day;
  final PackedLook? evening;
}

class PackedPiece {
  const PackedPiece(this.item, this.wears, {this.wearOnTheWay = false});

  final ClosetItem item;

  /// How many of the trip's looks use it.
  final int wears;

  /// The bulkiest coat and shoes travel on her, not in the bag.
  final bool wearOnTheWay;
}

class PackingPlan {
  const PackingPlan({
    required this.days,
    required this.pieces,
    required this.extras,
    required this.shortfalls,
    required this.culture,
    required this.load,
    required this.capacity,
    required this.washes,
  });

  final List<PackedDay> days;

  /// Closet pieces to pack, in the order they go in: shoes at the
  /// bottom, then bottoms, dresses, tops, outer layers, and bags last.
  final List<PackedPiece> pieces;
  final Map<Extra, int> extras;
  final Map<Shortfall, int> shortfalls;
  final Culture culture;

  /// How much room the packed pieces take, in the same units as
  /// [capacity]. Pieces worn on the way are left out.
  final double load;
  final double capacity;

  /// How many laundry days the plan counts on. Zero for a week or less.
  final int washes;

  /// 0 to 1 and beyond; above 1 the bag will not close.
  double get fill => capacity == 0 ? 0 : load / capacity;
}

/// How much room a piece takes. A warm coat is the size of four T-shirts.
double bulk(ClosetItem i) => switch (i.category) {
  Category.top => i.warmth == Warmth.warm ? 1.6 : 1.0,
  Category.bottom => i.warmth == Warmth.warm ? 1.8 : 1.4,
  Category.dress => i.warmth == Warmth.warm ? 2.0 : 1.4,
  Category.outerwear => switch (i.warmth) {
    Warmth.light => 2.0,
    Warmth.medium => 3.0,
    Warmth.warm => 4.5,
  },
  Category.shoes => 2.5,
  Category.bag => 1.0,
  Category.accessory => 0.3,
};

bool _neutral(ClosetItem i) {
  final c = HSLColor.fromColor(Color(i.color));
  return c.saturation < 0.15 || c.lightness < 0.15 || c.lightness > 0.9;
}

const _packOrder = [
  Category.shoes,
  Category.bottom,
  Category.dress,
  Category.top,
  Category.outerwear,
  Category.accessory,
  Category.bag,
];

/// Builds a suitcase for a trip out of her own closet.
///
/// The aim is the fewest pieces that dress every day: each day's look is
/// chosen by the same engine as the daily outfit, leaning toward pieces
/// already in the bag, so tops and bottoms get re-worn in new pairings
/// instead of each day bringing its own clothes.
///
///  * [forecast] has one entry per day of the trip.
///  * [activities] spread across the days; evening plans add a second
///    look to some of them.
///  * [culture] sets whether everyday looks should cover shoulders and
///    knees, and adds the scarf, cover-up or slip-on shoes that go with it.
///  * A cabin bag is packed tighter than a checked one: fewer shoes, one
///    bag, and a higher bar for adding a piece.
///
/// Deterministic: the same inputs give the same suitcase.
PackingPlan planPacking({
  required List<ClosetItem> closet,
  required List<DayForecast> forecast,
  required Set<TripActivity> activities,
  required Culture culture,
  Luggage luggage = Luggage.checked,
  StyleProfile profile = const StyleProfile(),
}) {
  final n = forecast.length;
  final carryOn = luggage == Luggage.carryOn;

  // Longer than a week counts on a wash each week, so wear limits renew.
  final weeks = n <= 7 ? 1 : (n / 7).ceil();
  final hotTrip =
      n > 0 && forecast.where((d) => d.band == Band.hot).length * 2 >= n;
  final limit = <Category, int>{
    Category.top: (hotTrip ? 1 : 2) * weeks,
    Category.bottom: (carryOn ? 4 : 3) * weeks,
    Category.dress: 2 * weeks,
    Category.outerwear: 1000,
    Category.shoes: 1000,
    Category.bag: 1000,
    Category.accessory: 1000,
  };
  // The most of each kind worth carrying.
  final maxKinds = <Category, int>{
    Category.outerwear: carryOn ? 1 : 2,
    Category.shoes: carryOn ? 2 : 3,
    Category.bag: carryOn ? 1 : 2,
    Category.accessory: carryOn ? 2 : 3,
  };
  final newPiece = carryOn ? 1.6 : 0.9;

  final dayActs = [
    for (final a in TripActivity.values)
      if (!a.evening && activities.contains(a)) a,
  ];
  if (dayActs.isEmpty) dayActs.add(TripActivity.sights);
  final dinner = activities.contains(TripActivity.dinner);
  final party = activities.contains(TripActivity.party);

  TripActivity? eveningOn(int i) {
    if (dinner && party) {
      return switch (i % 3) {
        0 => TripActivity.dinner,
        1 => TripActivity.party,
        _ => null,
      };
    }
    if (dinner) return i.isEven ? TripActivity.dinner : null;
    if (party) return i % 3 == (n < 2 ? 0 : 1) ? TripActivity.party : null;
    return null;
  }

  final wears = <String, int>{};
  final packed = <String, ClosetItem>{};
  int kinds(Category c) => packed.values.where((p) => p.category == c).length;

  Outfit? dress(DayForecast f, TripActivity act, Set<String> wornToday) {
    final request = OutfitRequest(
      mood: null,
      occasion: act.occasion,
      band: f.band,
      rain: f.rain,
      // A swimsuit day is the one time covering up is not expected.
      coverUp: culture.coverUpDaily && act != TripActivity.beach,
    );

    double bias(ClosetItem i, {required bool strict}) {
      final used = wears[i.id] ?? 0;
      final inBag = packed.containsKey(i.id);
      // Where covering up is the norm, a piece she has tagged as open
      // is the last resort: wearing a covering piece again comes first.
      if (strict && request.coverUp && i.coverage == Coverage.open) {
        return -1000;
      }
      var b = 0.0;
      if (inBag) {
        if (used >= limit[i.category]!) return strict ? -1000 : -3;
        // Already in the bag: wearing it again costs no room.
        b += maxKinds.containsKey(i.category) ? 3.5 : 2.0;
      } else {
        final most = maxKinds[i.category];
        if (most != null && kinds(i.category) >= most) {
          return strict ? -1000 : -4;
        }
        // A piece has to earn its place; one that goes with everything
        // earns it more easily, and a bulky one less.
        b -= newPiece + bulk(i) * (carryOn ? 0.35 : 0.15);
        if (_neutral(i)) b += 0.6;
      }
      // Not the same top for dinner as for the day.
      if (wornToday.contains(i.id) &&
          (i.category == Category.top || i.category == Category.dress)) {
        b -= 2.5;
      }
      return b;
    }

    for (final strict in const [true, false]) {
      final found = suggestOutfits(
        closet,
        request,
        count: 1,
        profile: profile,
        bias: (i) => bias(i, strict: strict),
      );
      // In the strict pass a look that leans on a used-up piece is no
      // look at all; fall through and allow a repeat instead.
      if (found.isNotEmpty && (!strict || found.first.score > -500)) {
        return found.first;
      }
    }
    return null;
  }

  void pack(Outfit o) {
    for (final p in o.pieces) {
      packed[p.id] = p;
      wears[p.id] = (wears[p.id] ?? 0) + 1;
    }
  }

  final days = <PackedDay>[];
  var missingOuter = 0, undressed = 0;
  for (var i = 0; i < n; i++) {
    final f = forecast[i];
    final act = dayActs[i % dayActs.length];
    final dayOutfit = dress(f, act, const {});
    if (dayOutfit == null) {
      undressed++;
    } else {
      pack(dayOutfit);
      if (dayOutfit.missingOuter) missingOuter++;
    }
    final eveAct = eveningOn(i);
    var eveOutfit = eveAct == null || dayOutfit == null
        ? null
        : dress(f, eveAct, {for (final p in dayOutfit.pieces) p.id});
    // A small closet may offer nothing different for the evening. The
    // same clothes again are not a second look, and are not counted as
    // a second wear.
    if (eveOutfit != null &&
        dayOutfit != null &&
        {for (final p in eveOutfit.pieces) p.id}.containsAll([
          for (final p in dayOutfit.pieces) p.id,
        ]) &&
        eveOutfit.pieces.length == dayOutfit.pieces.length) {
      eveOutfit = null;
    }
    if (eveOutfit != null) pack(eveOutfit);
    days.add(
      PackedDay(
        forecast: f,
        day: dayOutfit == null
            ? null
            : PackedLook(activity: act, outfit: dayOutfit),
        evening: eveOutfit == null
            ? null
            : PackedLook(activity: eveAct!, outfit: eveOutfit),
      ),
    );
  }

  // The bulkiest coat and the bulkiest shoes are worn on the way.
  ClosetItem? bulkiest(Category c) {
    ClosetItem? best;
    for (final p in packed.values) {
      if (p.category != c) continue;
      if (best == null || bulk(p) > bulk(best)) best = p;
    }
    return best;
  }

  final onTheWay = {
    ?bulkiest(Category.outerwear)?.id,
    if (kinds(Category.shoes) > 1) ?bulkiest(Category.shoes)?.id,
  };

  final pieces = [
    for (final c in _packOrder)
      for (final p in packed.values)
        if (p.category == c)
          PackedPiece(p, wears[p.id]!, wearOnTheWay: onTheWay.contains(p.id)),
  ];
  final load = pieces
      .where((p) => !p.wearOnTheWay)
      .fold(0.0, (sum, p) => sum + bulk(p.item));

  // ---- Extras -----------------------------------------------------------
  final extras = <Extra, int>{};
  final washDays = weeks - 1;
  final between = n <= 7 ? n : 7; // days between washes
  final rainy = forecast.where((d) => d.rain).length;
  final freezing = forecast.where((d) => d.band == Band.freezing).length;
  final sunny = forecast
      .where((d) => d.band == Band.hot || d.band == Band.warm)
      .length;
  final beach = activities.contains(TripActivity.beach);
  final onFoot =
      activities.contains(TripActivity.sights) ||
      activities.contains(TripActivity.outdoors);

  if (n > 0) {
    extras[Extra.underwear] = between + 1;
    extras[Extra.socks] = hotTrip ? (between / 2).ceil() : between;
    extras[Extra.sleepwear] = n > 5 ? 2 : 1;
  }
  if (rainy > 0) extras[Extra.umbrella] = 1;
  if (beach) {
    extras[Extra.swimwear] = n >= 5 ? 2 : 1;
    extras[Extra.beachCoverUp] = 1;
  }
  if (beach || sunny * 2 >= n && n > 0) {
    extras[Extra.sunHat] = 1;
    extras[Extra.sunglasses] = 1;
  }
  if (freezing > 0) extras[Extra.warmAccessories] = 1;
  if (freezing >= 2) extras[Extra.thermalLayer] = freezing >= 4 ? 2 : 1;

  final visitsSites = activities.contains(TripActivity.sights);
  if (culture.headscarf == Headscarf.always ||
      (culture.headscarf == Headscarf.atSites &&
          (visitsSites || culture.coverUpDaily))) {
    extras[Extra.headscarf] = 1;
  }
  // Something light with sleeves, to throw over whatever she has on.
  final needsLayer =
      (culture.coverUpDaily && sunny > 0) ||
      (culture.norm == DressNorm.sites && visitsSites);
  if (needsLayer) extras[Extra.modestLayer] = 1;
  if (culture.shoesOff) extras[Extra.slipOnShoes] = 1;
  if (onFoot && kinds(Category.shoes) == 0) extras[Extra.walkingShoes] = 1;

  // ---- What the closet can't cover --------------------------------------
  final shortfalls = <Shortfall, int>{};
  final hasOuter = closet.any((i) => i.category == Category.outerwear);
  if (missingOuter > 0 && !hasOuter) shortfalls[Shortfall.noOuter] = missingOuter;
  if (freezing > 0 &&
      hasOuter &&
      !closet.any(
        (i) => i.category == Category.outerwear && i.warmth == Warmth.warm,
      )) {
    shortfalls[Shortfall.noWarmOuter] = freezing;
  }
  if (culture.coverUpDaily) {
    bool clothes(ClosetItem i) =>
        i.category != Category.shoes && i.category != Category.bag;
    final open = packed.values
        .where((i) => clothes(i) && i.coverage == Coverage.open)
        .length;
    final unknown = packed.values
        .where((i) => clothes(i) && i.coverage == null)
        .length;
    if (open > 0) shortfalls[Shortfall.notCovering] = open;
    if (unknown > 0) shortfalls[Shortfall.coverageUnknown] = unknown;
  }
  if (undressed > 0) shortfalls[Shortfall.daysWithoutOutfit] = undressed;
  if (load > luggage.capacity) shortfalls[Shortfall.overCapacity] = 1;

  return PackingPlan(
    days: days,
    pieces: pieces,
    extras: extras,
    shortfalls: shortfalls,
    culture: culture,
    load: load,
    capacity: luggage.capacity,
    washes: washDays,
  );
}

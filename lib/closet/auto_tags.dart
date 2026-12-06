import 'closet_item.dart';

/// What the app worked out about a piece without asking.
class AutoTags {
  const AutoTags(
    this.category,
    this.warmth,
    this.formality, {
    this.recognised = true,
  });

  final Category category;
  final Warmth warmth;
  final Formality formality;

  /// False when the classifier recognised no clothing and the tags are
  /// a guess from the piece's shape.
  final bool recognised;
}

const _c = Category.top;

/// What each clothing label says about a piece. The keys are ImageNet
/// label ids. Type comes from the garment; warmth from its usual fabric
/// and weight (a cardigan is a knit, a jersey is light cotton); and
/// dressiness from its style (a gown is dressy, jeans are casual).
const _known = <String, AutoTags>{
  // Tops
  'n03595614': AutoTags(_c, Warmth.light, Formality.casual), // jersey, T-shirt
  'n04370456': AutoTags(_c, Warmth.warm, Formality.casual), // sweatshirt
  'n02963159': AutoTags(_c, Warmth.warm, Formality.casual), // cardigan
  'n03877472': AutoTags(_c, Warmth.light, Formality.casual), // pajama
  'n02892767': AutoTags(_c, Warmth.light, Formality.casual), // brassiere
  'n02837789': AutoTags(_c, Warmth.light, Formality.casual), // bikini
  'n03710637': AutoTags(_c, Warmth.light, Formality.casual), // maillot
  'n03710721': AutoTags(_c, Warmth.light, Formality.casual), // tank suit
  // Bottoms
  'n03594734': AutoTags(
    Category.bottom,
    Warmth.medium,
    Formality.casual,
  ), // jean
  'n03770439': AutoTags(
    Category.bottom,
    Warmth.light,
    Formality.casual,
  ), // miniskirt
  'n03866082': AutoTags(
    Category.bottom,
    Warmth.medium,
    Formality.smart,
  ), // overskirt
  'n04136333': AutoTags(
    Category.bottom,
    Warmth.light,
    Formality.casual,
  ), // sarong
  'n04371430': AutoTags(
    Category.bottom,
    Warmth.light,
    Formality.casual,
  ), // trunks
  // Dresses
  'n03450230': AutoTags(
    Category.dress,
    Warmth.medium,
    Formality.dressy,
  ), // gown
  'n03534580': AutoTags(
    Category.dress,
    Warmth.medium,
    Formality.dressy,
  ), // hoopskirt
  'n02667093': AutoTags(
    Category.dress,
    Warmth.medium,
    Formality.smart,
  ), // abaya
  'n04532106': AutoTags(
    Category.dress,
    Warmth.medium,
    Formality.dressy,
  ), // vestment
  // Outerwear
  'n04479046': AutoTags(
    Category.outerwear,
    Warmth.medium,
    Formality.smart,
  ), // trench
  'n03404251': AutoTags(
    Category.outerwear,
    Warmth.warm,
    Formality.dressy,
  ), // fur coat
  'n03045698': AutoTags(
    Category.outerwear,
    Warmth.warm,
    Formality.smart,
  ), // cloak
  'n03980874': AutoTags(
    Category.outerwear,
    Warmth.medium,
    Formality.casual,
  ), // poncho
  'n04350905': AutoTags(
    Category.outerwear,
    Warmth.medium,
    Formality.smart,
  ), // suit
  'n03630383': AutoTags(
    Category.outerwear,
    Warmth.light,
    Formality.smart,
  ), // lab coat
  'n03617480': AutoTags(
    Category.outerwear,
    Warmth.light,
    Formality.smart,
  ), // kimono
  'n02669723': AutoTags(
    Category.outerwear,
    Warmth.medium,
    Formality.smart,
  ), // robe
  'n03763968': AutoTags(
    Category.outerwear,
    Warmth.medium,
    Formality.smart,
  ), // uniform
  'n02916936': AutoTags(
    Category.outerwear,
    Warmth.light,
    Formality.casual,
  ), // vest
  // Shoes
  'n04120489': AutoTags(
    Category.shoes,
    Warmth.medium,
    Formality.casual,
  ), // running shoe
  'n04133789': AutoTags(
    Category.shoes,
    Warmth.light,
    Formality.casual,
  ), // sandal
  'n03680355': AutoTags(
    Category.shoes,
    Warmth.medium,
    Formality.smart,
  ), // loafer
  'n03124043': AutoTags(
    Category.shoes,
    Warmth.warm,
    Formality.casual,
  ), // cowboy boot
  'n03047690': AutoTags(
    Category.shoes,
    Warmth.medium,
    Formality.casual,
  ), // clog
  // Bags
  'n04026417': AutoTags(Category.bag, Warmth.medium, Formality.smart), // purse
  'n02769748': AutoTags(
    Category.bag,
    Warmth.medium,
    Formality.casual,
  ), // backpack
  'n03709823': AutoTags(
    Category.bag,
    Warmth.medium,
    Formality.casual,
  ), // mailbag
  // Accessories: ties, scarves and wraps, and the small things worn with them.
  // (ImageNet has no "scarf" class; "stole" and "feather boa" are its scarf-like wraps.)
  'n04591157': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.smart,
  ), // Windsor tie
  'n02883205': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.dressy,
  ), // bow tie
  'n02865351': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.smart,
  ), // bolo tie
  'n04325704': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.dressy,
  ), // stole
  'n03325584': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.dressy,
  ), // feather boa
  'n03814906': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.dressy,
  ), // necklace
  'n04356056': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.casual,
  ), // sunglasses
  'n04355933': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.casual,
  ), // sunglass
  'n03124170': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.casual,
  ), // cowboy hat
  'n04259630': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.casual,
  ), // sombrero
  'n02869837': AutoTags(
    Category.accessory,
    Warmth.light,
    Formality.smart,
  ), // bonnet
};

/// Labels that name a fabric, not a garment. They say nothing about
/// what the piece is, so they don't vote on its type, but they do say
/// how warm or dressy it is: wool trousers are still trousers, and warm.
const _wool = 'n04599235';
const _velvet = 'n04525038';

/// Shoes and bags need a firmer vote than clothes. A patterned sweater
/// can draw a weak "mailbag" vote; a real bag draws a strong one.
const _accessoryFloor = 0.30;
const _clothingFloor = 0.08;

/// Works out type, warmth and dressiness from what an image classifier
/// saw ([predictions]: label id and probability) and the piece's shape
/// ([aspect]: width divided by height).
///
/// The classifier's vote is pooled by clothing type first, so "cardigan
/// 20%, sweatshirt 15%, jean 25%" reads as a top, not a bottom. Within
/// the winning type, the likeliest label sets warmth and dressiness.
/// If no clothing label gets a real share of the vote, the shape decides
/// the type and the rest is left in the middle.
AutoTags inferTags(
  List<(String id, double p)> predictions, {
  required double aspect,
  bool small = false,
}) {
  final byCategory = <Category, double>{};
  final best = <Category, (AutoTags, double)>{};
  var wool = 0.0, velvet = 0.0;
  for (final (id, p) in predictions) {
    if (id == _wool) wool += p;
    if (id == _velvet) velvet += p;
    final tags = _known[id];
    if (tags == null) continue;
    byCategory[tags.category] = (byCategory[tags.category] ?? 0) + p;
    if (p > (best[tags.category]?.$2 ?? 0)) best[tags.category] = (tags, p);
  }

  /// Applies what the fabric says on top of what the garment says.
  AutoTags withFabric(AutoTags t) => AutoTags(
    t.category,
    wool >= 0.1 ? Warmth.warm : t.warmth,
    velvet >= 0.1 ? Formality.dressy : t.formality,
    recognised: t.recognised,
  );

  final ranked = byCategory.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  for (final entry in ranked) {
    final accessory =
        entry.key == Category.shoes ||
        entry.key == Category.bag ||
        entry.key == Category.accessory;
    if (entry.value >= (accessory ? _accessoryFloor : _clothingFloor)) {
      return withFabric(best[entry.key]!.$1);
    }
  }

  // Shape alone: long and narrow hangs like trousers or a long dress;
  // low and wide sits like shoes; anything else is most often a top.
  // A small, long or flat piece next to bigger ones is a tie or a scarf,
  // not trousers or shoes.
  final category = small && (aspect < 0.5 || aspect > 1.9)
      ? Category.accessory
      : aspect < 0.5
      ? Category.bottom
      : aspect > 1.9
      ? Category.shoes
      : Category.top;
  return withFabric(
    AutoTags(category, Warmth.medium, Formality.casual, recognised: false),
  );
}

/// One piece found in a photo of several: what the classifier and the
/// shape say, and how big it is next to the others.
typedef PieceGuess = ({AutoTags tags, double aspect, double area});

/// Settles the categories of pieces unpacked from ONE photo, using the
/// outfit as a whole. The classifier alone is weak on trousers and
/// blouses (it has no such labels), so when it recognised nothing:
///   * the narrowest big piece becomes the bottom (trousers hang long
///     and narrow) and the widest the top (a blouse is as wide as tall);
///   * a small piece next to bigger ones is an accessory (tie, scarf).
/// Pieces the classifier did recognise keep their category.
List<AutoTags> reconcileOutfit(List<PieceGuess> pieces) {
  if (pieces.length < 2) return [for (final p in pieces) p.tags];
  final biggest = pieces.map((p) => p.area).reduce((a, b) => a > b ? a : b);
  bool isSmall(PieceGuess p) => p.area < biggest * 0.2;

  final out = [for (final p in pieces) p.tags];
  AutoTags retag(AutoTags t, Category c) =>
      AutoTags(c, t.warmth, t.formality, recognised: t.recognised);

  final open = <int>[]; // big pieces the classifier knew nothing about
  for (var i = 0; i < pieces.length; i++) {
    final p = pieces[i];
    if (p.tags.recognised) continue;
    if (isSmall(p)) {
      out[i] = retag(p.tags, Category.accessory);
    } else {
      open.add(i);
    }
  }
  if (open.length >= 2) {
    open.sort((a, b) => pieces[a].aspect.compareTo(pieces[b].aspect));
    out[open.first] = retag(out[open.first], Category.bottom);
    for (final i in open.skip(1)) {
      out[i] = retag(out[i], Category.top);
    }
  }
  return out;
}

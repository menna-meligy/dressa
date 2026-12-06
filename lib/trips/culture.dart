/// How people generally dress in public in a country, as far as it
/// changes what a visitor should pack.
///
/// This is broad guidance, not law and not a promise: customs differ
/// between a capital and a village, a resort and a shrine, and they
/// change. The app says so wherever it shows these.
enum DressNorm {
  /// Nothing particular beyond the weather.
  relaxed,

  /// Everyday dress is relaxed, but religious sites expect covered
  /// shoulders and knees.
  sites,

  /// Covered shoulders and knees are the norm in public.
  modest,

  /// Loose clothes with long sleeves and full-length hems are the norm.
  covered,
}

/// Whether a visiting woman needs something to cover her hair.
enum Headscarf {
  no,

  /// Asked for inside mosques, and in some churches and shrines.
  atSites,

  /// Required in public.
  always,
}

class Culture {
  const Culture(
    this.norm, {
    this.headscarf = Headscarf.no,
    this.shoesOff = false,
    this.swimwearAtBeachOnly = false,
  });

  final DressNorm norm;
  final Headscarf headscarf;

  /// Shoes come off at temples and in homes often enough to pack for it.
  final bool shoesOff;

  /// Swimwear belongs on the beach or by the pool, with a cover-up for
  /// the walk there.
  final bool swimwearAtBeachOnly;

  /// True when everyday outfits, not only temple visits, should cover
  /// shoulders and knees.
  bool get coverUpDaily => norm == DressNorm.modest || norm == DressNorm.covered;
}

const _relaxed = Culture(DressNorm.relaxed);

const _sites = Culture(DressNorm.sites);
const _sitesScarf = Culture(DressNorm.sites, headscarf: Headscarf.atSites);
const _sitesShoes = Culture(DressNorm.sites, shoesOff: true);
const _modest = Culture(
  DressNorm.modest,
  headscarf: Headscarf.atSites,
  swimwearAtBeachOnly: true,
);
const _modestShoes = Culture(
  DressNorm.modest,
  headscarf: Headscarf.atSites,
  shoesOff: true,
  swimwearAtBeachOnly: true,
);
const _covered = Culture(
  DressNorm.covered,
  headscarf: Headscarf.atSites,
  swimwearAtBeachOnly: true,
);
const _coveredScarf = Culture(
  DressNorm.covered,
  headscarf: Headscarf.always,
  swimwearAtBeachOnly: true,
);

/// By two-letter country code. Countries not listed are [DressNorm.relaxed].
const _byCountry = <String, Culture>{
  // A headscarf is required of women in public.
  'IR': _coveredScarf, 'AF': _coveredScarf,
  // Loose, long clothes are the norm.
  'SA': _covered, 'YE': _covered, 'SD': _covered, 'SO': _covered,
  'IQ': _covered, 'LY': _covered, 'PK': _covered, 'MR': _covered,
  // Shoulders and knees covered in public.
  'AE': _modest, 'QA': _modest, 'KW': _modest, 'BH': _modest, 'OM': _modest,
  'EG': _modest, 'JO': _modest, 'MA': _modest, 'DZ': _modest, 'TN': _modest,
  'SY': _modest, 'PS': _modest, 'BD': _modest, 'BN': _modest, 'MV': _modest,
  'TZ': _modest, 'UZ': _modest, 'SN': _modest,
  'IN': _modestShoes, 'LK': _modestShoes, 'NP': _modestShoes,
  'ID': _modestShoes, 'MY': _modestShoes,
  // Relaxed day to day; religious sites expect covering up.
  'IT': _sites, 'VA': _sites, 'ES': _sites, 'PT': _sites, 'GR': _sites,
  'MT': _sites, 'CY': _sites, 'HR': _sites, 'MX': _sites, 'PE': _sites,
  'PH': _sites, 'ET': _sites, 'IL': _sites,
  'TR': _sitesScarf, 'LB': _sitesScarf, 'RU': _sitesScarf, 'GE': _sitesScarf,
  'AM': _sitesScarf, 'BA': _sitesScarf, 'AZ': _sitesScarf, 'KZ': _sitesScarf,
  'TH': _sitesShoes, 'KH': _sitesShoes, 'LA': _sitesShoes, 'MM': _sitesShoes,
  'VN': _sitesShoes, 'JP': _sitesShoes, 'KR': _sitesShoes, 'TW': _sitesShoes,
  'BT': _sitesShoes,
};

/// The dress customs to pack for in a country. Unknown countries get the
/// relaxed default.
Culture cultureFor(String countryCode) =>
    _byCountry[countryCode.toUpperCase()] ?? _relaxed;

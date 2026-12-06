import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/engine/colour_name.dart';
import 'package:dressa/engine/morning_brief.dart';
import 'package:dressa/engine/shop_check.dart';
import 'package:dressa/engine/style_profile.dart';
import 'package:dressa/engine/wishlist.dart';
import 'package:dressa/l10n/strings.dart';
import 'package:dressa/notify/morning_sync.dart';
import 'package:dressa/notify/notify_settings.dart';
import 'package:dressa/state/check_in.dart';
import 'package:dressa/trips/forecast.dart';

const grey = 0xFF808080, black = 0xFF101010, white = 0xFFFAFAFA;
const red = 0xFFC62828, green = 0xFF2E7D32, navy = 0xFF14213D;

/// A yellow-green, a quarter of the colour wheel from red.
const lime = 0xFF6FA82A;

ClosetItem item(
  String id,
  Category category, {
  Warmth warmth = Warmth.medium,
  Formality formality = Formality.casual,
  int color = grey,
}) => ClosetItem(
  id: id,
  category: category,
  warmth: warmth,
  formality: formality,
  color: color,
  createdAt: DateTime(2026),
);

DayForecast day(
  DateTime date, {
  double high = 20,
  double low = 14,
  bool rain = false,
}) => DayForecast(date: date, high: high, low: low, rain: rain);

void main() {
  const en = SEn();

  group('checking a piece in a shop', () {
    test('a piece that goes with several of hers is worth buying', () {
      final closet = [
        for (var i = 0; i < 4; i++) item('b$i', Category.bottom),
        item('t0', Category.top, color: red),
      ];
      final check = checkPiece(item('new', Category.top, color: navy), closet);
      expect(check.verdict, Verdict.buy);
      expect(check.count, 4);
      expect(check.countsAsOutfits, isTrue);
      expect(check.similar, isEmpty);
    });

    test('her third near-identical top is a skip', () {
      final closet = [
        item('t1', Category.top, color: black),
        item('t2', Category.top, color: 0xFF151515),
        for (var i = 0; i < 4; i++) item('b$i', Category.bottom),
      ];
      final check = checkPiece(item('new', Category.top, color: black), closet);
      expect(check.similar, hasLength(2));
      expect(check.verdict, Verdict.skip);
    });

    test('same colour but a different weight is not a twin', () {
      final light = item('a', Category.top, color: black, warmth: Warmth.light);
      final warm = item('b', Category.top, color: black, warmth: Warmth.warm);
      expect(isSimilar(light, warm), isFalse);
      expect(isSimilar(light, item('c', Category.bottom, color: black)), isFalse);
      // A pale and a dark shade of the same hue read as different pieces.
      expect(
        isSimilar(
          item('p', Category.top, color: 0xFFF2B8B8),
          item('q', Category.top, color: 0xFF7A1010),
        ),
        isFalse,
      );
    });

    test('a colour that clashes with everything she owns is a skip', () {
      // Hues between a sixth and a third of the wheel apart clash.
      final closet = [
        for (var i = 0; i < 3; i++) item('b$i', Category.bottom, color: lime),
        item('t', Category.top, color: lime),
      ];
      final check = checkPiece(item('new', Category.top, color: red), closet);
      expect(check.goesWith, isEmpty);
      expect(check.verdict, Verdict.skip);
    });

    test('filling a wishlist gap is worth buying', () {
      // Tops and bottoms but nothing to put on top.
      final closet = [
        item('t', Category.top),
        item('b', Category.bottom),
      ];
      expect(findGaps(closet).map((g) => g.kind), contains(GapKind.outer));
      final check = checkPiece(item('coat', Category.outerwear), closet);
      expect(check.fills, GapKind.outer);
      expect(check.verdict, Verdict.buy);
    });

    test('one or two matches is a maybe', () {
      final closet = [
        item('b1', Category.bottom),
        item('t1', Category.top),
        item('o', Category.outerwear, warmth: Warmth.warm),
        item('o2', Category.outerwear, warmth: Warmth.light),
        item('s', Category.shoes),
        item('g', Category.bag),
        item('d', Category.dress, formality: Formality.dressy),
      ];
      final check = checkPiece(item('new', Category.top, color: navy), closet);
      expect(check.count, 1);
      expect(check.verdict, Verdict.maybe);
    });

    test('dressy with casual only is too far apart to pair', () {
      final closet = [
        for (var i = 0; i < 3; i++) item('b$i', Category.bottom),
      ];
      final gown = item('new', Category.top, formality: Formality.dressy);
      expect(checkPiece(gown, closet).goesWith, isEmpty);
    });

    test('with an empty closet there is nothing to judge against', () {
      expect(checkPiece(item('new', Category.top), const []).verdict, Verdict.maybe);
      expect(
        checkPiece(item('new', Category.dress), const []).verdict,
        Verdict.maybe,
      );
    });

    test('the reasons say what was found', () {
      final closet = [
        for (var i = 0; i < 4; i++) item('b$i', Category.bottom),
        item('t', Category.top, color: red),
      ];
      final piece = item('new', Category.top, color: navy);
      expect(
        en.verdictReasons(checkPiece(piece, closet), piece),
        contains('It makes 4 new outfits.'),
      );
    });
  });

  group('naming colours', () {
    test('everyday names', () {
      expect(colourName(black), ColourName.black);
      expect(colourName(white), ColourName.white);
      expect(colourName(grey), ColourName.grey);
      expect(colourName(red), ColourName.red);
      expect(colourName(green), ColourName.green);
      expect(colourName(navy), ColourName.navy);
      expect(colourName(0xFF1E88E5), ColourName.blue);
      expect(colourName(0xFFF5EBD7), ColourName.cream);
      expect(colourName(0xFFC8AD8D), ColourName.beige);
      expect(colourName(0xFF5D4037), ColourName.brown);
      expect(colourName(0xFFF8BBD0), ColourName.pink);
      expect(colourName(0xFFFDD835), ColourName.yellow);
      expect(colourName(0xFF7B1FA2), ColourName.purple);
    });

    test('a piece is named by colour and kind', () {
      expect(en.pieceName(item('t', Category.top, color: navy)), 'navy top');
      expect(
        en.pieceName(
          item('o', Category.outerwear, color: black, warmth: Warmth.warm),
        ),
        'black coat',
      );
      expect(
        en.pieceName(item('o', Category.outerwear, color: 0xFFC8AD8D)),
        'beige jacket',
      );
    });
  });

  group('the morning message', () {
    final closet = [
      item('t1', Category.top, color: navy),
      item('t2', Category.top, color: white),
      item('t3', Category.top, color: red),
      item('b1', Category.bottom, color: black),
      item('b2', Category.bottom, color: grey),
      item('coat', Category.outerwear, color: 0xFFC8AD8D, warmth: Warmth.warm),
      item('shoes', Category.shoes, color: black),
    ];
    final monday = DateTime(2026, 11, 23);
    final saturday = DateTime(2026, 11, 28);

    test('workdays are work until she teaches otherwise', () {
      const profile = StyleProfile();
      expect(guessOccasion(monday, profile), Occasion.work);
      expect(guessOccasion(saturday, profile), Occasion.casual);
      // A Sunday-to-Thursday week.
      expect(
        guessOccasion(saturday, profile, workdays: {7, 1, 2, 3, 4}),
        Occasion.casual,
      );
      expect(
        guessOccasion(DateTime(2026, 11, 29), profile, workdays: {7, 1, 2, 3, 4}),
        Occasion.work,
      );
    });

    test('two Mondays at home make Monday a home day', () {
      var profile = const StyleProfile();
      profile = profile.withHabit(monday.weekday, Occasion.home.name);
      // Once is not a habit yet.
      expect(guessOccasion(monday, profile), Occasion.work);
      profile = profile.withHabit(monday.weekday, Occasion.home.name);
      expect(guessOccasion(monday, profile), Occasion.home);
      // Other days are untouched.
      expect(guessOccasion(monday.add(const Duration(days: 1)), profile), Occasion.work);
    });

    test('a cold wet day: coat on, umbrella, and how much colder', () {
      final brief = composeBrief(
        closet: closet,
        day: day(monday, high: 9, low: 3, rain: true),
        yesterday: day(
          monday.subtract(const Duration(days: 1)),
          high: 17,
          low: 11,
        ),
      );
      expect(brief.outfit, isNotNull);
      expect(brief.outfit!.outerwear?.id, 'coat');
      expect(brief.occasion, Occasion.work);
      expect(brief.alerts, contains(BriefAlert.umbrella));
      expect(brief.alerts, contains(BriefAlert.coat));
      expect(brief.alerts, contains(BriefAlert.muchColder));
      expect(brief.change, -8);

      expect(en.briefTitle(brief), '7° and rainy · a heavy-coat day');
      final body = en.briefBody(brief);
      expect(body, startsWith('For work: beige coat, '));
      expect(body, contains('black shoes'));
      expect(body, contains('Take an umbrella.'));
      expect(body, contains('8° colder than yesterday.'));
    });

    test('a small change in temperature is not worth a line', () {
      final brief = composeBrief(
        closet: closet,
        day: day(monday, high: 20, low: 14),
        yesterday: day(monday, high: 22, low: 16),
      );
      expect(brief.alerts, isEmpty);
    });

    test('cold and nothing to put on top says so', () {
      final brief = composeBrief(
        closet: [item('t', Category.top), item('b', Category.bottom)],
        day: day(monday, high: 4, low: -1),
      );
      expect(brief.alerts, [BriefAlert.noOuter]);
    });

    test('an empty closet gives a brief with no outfit', () {
      final brief = composeBrief(closet: const [], day: day(monday));
      expect(brief.outfit, isNull);
    });

    test('a week of mornings is not the same outfit seven times', () {
      final briefs = composeWeek(
        closet: closet,
        days: [for (var i = 0; i < 7; i++) day(monday.add(Duration(days: i)))],
      );
      expect(briefs, hasLength(7));
      for (var i = 1; i < briefs.length; i++) {
        expect(
          briefs[i].outfit!.top!.id,
          isNot(briefs[i - 1].outfit!.top!.id),
          reason: 'day $i repeats the top from the day before',
        );
      }
      expect({for (final b in briefs) b.outfit!.top!.id}, hasLength(3));
    });

    test('messages are set for the chosen time, future mornings only', () {
      final briefs = composeWeek(
        closet: closet,
        days: [for (var i = 0; i < 4; i++) day(monday.add(Duration(days: i)))],
      );
      const settings = NotifySettings(enabled: true, hour: 7, minute: 15);

      // Opened at 6am Monday: today's is still to come.
      var messages = planMornings(
        briefs: briefs,
        settings: settings,
        now: DateTime(2026, 11, 23, 6),
        strings: en,
      );
      expect(messages, hasLength(4));
      expect(messages.first.when, DateTime(2026, 11, 23, 7, 15));
      expect(messages.last.when, DateTime(2026, 11, 26, 7, 15));
      expect(messages.first.title, contains('°'));
      expect(messages.first.body, startsWith('For work: '));

      // Opened at 9am: today's time has passed.
      messages = planMornings(
        briefs: briefs,
        settings: settings,
        now: DateTime(2026, 11, 23, 9),
        strings: en,
      );
      expect(messages, hasLength(3));
      expect(messages.first.when, DateTime(2026, 11, 24, 7, 15));

      // Already dressed at 6am: no nudge for today.
      messages = planMornings(
        briefs: briefs,
        settings: settings,
        now: DateTime(2026, 11, 23, 6),
        strings: en,
        wornToday: true,
      );
      expect(messages, hasLength(3));
    });

    test('no outfit, no notification', () {
      final briefs = composeWeek(closet: const [], days: [day(monday)]);
      expect(
        planMornings(
          briefs: briefs,
          settings: const NotifySettings(enabled: true),
          now: DateTime(2026, 11, 22),
          strings: en,
        ),
        isEmpty,
      );
    });

    test('settings survive being saved and read back', () {
      const s = NotifySettings(
        enabled: true,
        hour: 6,
        minute: 45,
        workdays: {7, 1, 2, 3, 4},
      );
      final back = NotifySettings.decode(s.encode());
      expect(back.enabled, isTrue);
      expect(back.hour, 6);
      expect(back.minute, 45);
      expect(back.workdays, {7, 1, 2, 3, 4});
      // Nothing saved, or something unreadable: the defaults.
      expect(NotifySettings.decode(null).enabled, isFalse);
      expect(NotifySettings.decode('not json').hour, 7);
    });
  });
}

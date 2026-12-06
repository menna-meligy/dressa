import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/engine/outfit_engine.dart';
import 'package:dressa/engine/style_profile.dart';
import 'package:dressa/engine/wishlist.dart';
import 'package:dressa/engine/colour_name.dart';
import 'package:dressa/engine/cycle.dart';
import 'package:dressa/engine/morning_brief.dart';
import 'package:dressa/engine/shop_check.dart';
import 'package:dressa/l10n/strings.dart';
import 'package:dressa/state/check_in.dart';
import 'package:dressa/state/profile_state.dart';
import 'package:dressa/theme/mood.dart';
import 'package:dressa/trips/culture.dart';
import 'package:dressa/trips/forecast.dart';
import 'package:dressa/trips/packing.dart';
import 'package:dressa/weather/weather.dart';

import 'app_flow_test.dart';

final _arabic = RegExp(r'[؀-ۿ]');
final _latinWord = RegExp(r'[A-Za-z]{3,}');

ClosetItem item(String id, Category c) => ClosetItem(
  id: id,
  category: c,
  warmth: Warmth.medium,
  formality: Formality.casual,
  color: 0xFF808080,
  createdAt: DateTime(2026),
);

void main() {
  const ar = SAr(), en = SEn();

  test('every name of a thing is translated', () {
    final all = [
      for (final v in Mood.values) ar.mood(v),
      for (final v in Occasion.values) ar.occasion(v),
      for (final v in PaletteChoice.values) ar.palette(v),
      for (final v in Category.values) ar.category(v),
      for (final v in Warmth.values) ar.warmth(v),
      for (final v in Formality.values) ar.formality(v),
      for (final v in StyleTag.values) ar.styleTag(v),
      for (final v in CyclePhase.values) ar.phaseLine(v),
      for (final v in CyclePhase.values) ar.cycleEstimate(v, 3),
    ];
    for (final text in all) {
      expect(text, matches(_arabic));
      expect(text, isNot(matches(_latinWord)), reason: text);
    }
  });

  test('trips, shop and the morning message are translated', () {
    final t = item('t', Category.top), b = item('b', Category.bottom);
    final day = DayForecast(
      date: DateTime(2027, 3, 1),
      high: 12,
      low: 6,
      rain: true,
    );
    final brief = composeBrief(closet: [t, b], day: day);
    final all = [
      for (final v in Band.values) ar.bandLabel(v),
      for (final v in Occasion.values) ar.pickFor(v),
      for (final v in BriefAlert.values) ar.alert(v, -6),
      for (final v in ColourName.values) ar.colour(v),
      for (final v in Category.values) ar.pieceName(item('x', v)),
      for (final v in Coverage.values) ar.coverage(v),
      for (final v in TripActivity.values) ar.tripActivity(v),
      for (final v in Luggage.values) ar.luggage(v),
      for (final v in Luggage.values) ar.bagFill(80, v),
      for (final v in Extra.values)
        for (final n in [1, 2, 5]) ar.extra(v, n),
      for (final v in Shortfall.values)
        for (final n in [1, 2, 5, 12]) ar.shortfall(v, n),
      for (final code in ['IR', 'SA', 'AE', 'IN', 'IT', 'TR', 'JP', 'ZZ'])
        ...ar.cultureNotes(cultureFor(code)),
      for (final v in Verdict.values) ar.verdict(v),
      for (final c in Category.values)
        ...ar.verdictReasons(checkPiece(item('x', c), [t, b]), item('x', c)),
      for (var d = 1; d <= 7; d++) ar.weekdayShort(d),
      ar.briefTitle(brief),
      ar.briefBody(brief),
      ar.dateRange(DateTime(2027, 3, 1), DateTime(2027, 4, 2)),
      ar.washNote(1),
      ar.washNote(2),
      ar.packedCount(2, 9),
      ar.tripsEmptyBody,
      ar.customsDisclaimer,
      ar.checkPieceBody,
      ar.morningIntro,
      ar.morningPhoneOnly,
      ar.stepBack,
    ];
    for (final text in all) {
      expect(text, matches(_arabic), reason: text);
      expect(text, isNot(matches(_latinWord)), reason: text);
    }
    // The body names the pieces and carries the umbrella.
    expect(ar.briefBody(brief), contains('مظلّة'));
    expect(ar.briefBody(brief), contains('قطعة علوية'));
  });

  test('Arabic counts use the right plural form', () {
    expect(ar.pieces(0), 'لا قطع بعد');
    expect(ar.pieces(1), 'قطعة واحدة');
    expect(ar.pieces(2), 'قطعتان');
    expect(ar.pieces(5), '5 قطع');
    expect(ar.pieces(11), '11 قطعة');
    expect(ar.newOutfits(3), '3 إطلالات جديدة');
  });

  test('greeting, date and weather read in Arabic', () {
    expect(
      ar.greeting(DateTime(2026, 11, 11, 8), 'منّة'),
      'صباح الخير يا منّة',
    );
    expect(ar.greeting(DateTime(2026, 11, 11, 20), ''), 'مساء الخير');
    expect(ar.dateLine(DateTime(2026, 11, 11)), 'الأربعاء 11 نوفمبر');
    const w = Weather(feelsLike: 12.4, rain: false, windy: true);
    expect(ar.weatherLine(w), '12° ورياح · يوم الطبقات');
    expect(ar.weatherLine(w, mood: Mood.cozy), contains('المعطف الثقيل'));
  });

  test('every wishlist gap has an Arabic title and reason', () {
    final closets = [
      [item('t', Category.top)],
      [item('b', Category.bottom)],
      [
        for (var i = 0; i < 4; i++) item('t$i', Category.top),
        item('b', Category.bottom),
      ],
      [
        item('t', Category.top),
        for (var i = 0; i < 4; i++) item('b$i', Category.bottom),
      ],
    ];
    final kinds = <GapKind>{};
    for (final closet in closets) {
      for (final g in findGaps(closet)) {
        kinds.add(g.kind);
        expect(ar.gapTitle(g), matches(_arabic));
        expect(ar.gapReason(g), matches(_arabic));
        expect(en.gapTitle(g), g.title);
      }
    }
    expect(
      kinds,
      containsAll([
        GapKind.top,
        GapKind.bottom,
        GapKind.anotherTop,
        GapKind.anotherBottom,
        GapKind.outer,
      ]),
    );
  });

  test('styling line is Arabic for every mood, occasion and layer case', () {
    final closet = [
      item('t', Category.top),
      item('b', Category.bottom),
      item('o', Category.outerwear),
    ];
    for (final mood in Mood.values) {
      for (final occasion in Occasion.values) {
        for (final band in Band.values) {
          for (final own in [closet, closet.sublist(0, 2)]) {
            final r = OutfitRequest(mood: mood, occasion: occasion, band: band);
            final line = ar.stylingLine(suggestOutfits(own, r).first, r);
            expect(line, matches(_arabic));
            expect(line, isNot(matches(_latinWord)), reason: line);
          }
        }
      }
    }
  });

  testWidgets('the app runs right to left in Arabic', (tester) async {
    final container = await pumpApp(
      tester,
      name: 'منّة',
      closet: [item('t', Category.top), item('b', Category.bottom)],
    );
    await container.read(languageProvider.notifier).set('ar');
    await tester.pumpAndSettle();

    expect(find.text('كيف تودّين أن تشعري اليوم؟'), findsOneWidget);
    expect(find.text('How do you want to feel?'), findsNothing);
    expect(
      Directionality.of(
        tester.element(find.text('كيف تودّين أن تشعري اليوم؟')),
      ),
      TextDirection.rtl,
    );

    await tapText(tester, 'ناعمة');
    await tapText(tester, 'العمل');
    await tapText(tester, 'نسّقي لي إطلالتي');
    expect(find.text('سأرتدي هذه'), findsOneWidget);

    for (final tab in ['الخزانة', 'المرآة', 'السفر', 'التسوّق']) {
      await tapText(tester, tab);
    }
    expect(find.text('يستحقّ الشراء'), findsOneWidget);
    expect(find.text('افحصي القطعة قبل الشراء'), findsOneWidget);

    // No English left on the tab bar.
    for (final word in ['Today', 'Closet', 'Mirror', 'Trips', 'Shop']) {
      expect(find.text(word), findsNothing);
    }
  });

  testWidgets('language can be switched from the profile page', (tester) async {
    final container = await pumpApp(tester, name: 'Sara');
    await tester.tap(find.bySemanticsLabel('Your profile'));
    await tester.pumpAndSettle();
    await tapText(tester, 'العربية');
    expect(container.read(languageProvider), 'ar');
    expect(find.text('أسلوبكِ'), findsOneWidget);
    await tapText(tester, 'English');
    expect(find.text('Your style'), findsOneWidget);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/engine/outfit_engine.dart';
import 'package:dressa/state/check_in.dart';
import 'package:dressa/theme/mood.dart';
import 'package:dressa/weather/weather.dart';

ClosetItem item(
  String id,
  Category category, {
  Warmth warmth = Warmth.medium,
  Formality formality = Formality.casual,
  int color = 0xFF808080,
}) => ClosetItem(
  id: id,
  category: category,
  warmth: warmth,
  formality: formality,
  color: color,
  createdAt: DateTime(2026),
);

OutfitRequest req({
  Mood mood = Mood.calm,
  Occasion occasion = Occasion.casual,
  Band band = Band.mild,
  PaletteChoice? palette,
  bool rain = false,
}) => OutfitRequest(
  mood: mood,
  occasion: occasion,
  band: band,
  palette: palette,
  rain: rain,
);

void main() {
  group('temperature bands', () {
    test('follow the agreed thresholds', () {
      expect(bandFor(9.9), Band.freezing);
      expect(bandFor(10), Band.cold);
      expect(bandFor(15.9), Band.cold);
      expect(bandFor(16), Band.mild);
      expect(bandFor(22), Band.warm);
      expect(bandFor(28), Band.hot);
    });

    test('a cozy mood dresses one band warmer', () {
      expect(bandFor(18), Band.mild);
      expect(bandFor(18, mood: Mood.cozy), Band.cold);
    });
  });

  group('weather', () {
    Map<String, Object?> forecast() => {
      'current': {'apparent_temperature': 5.0, 'wind_speed_10m': 34.0},
      'hourly': {
        'time': [
          for (var h = 0; h < 24; h++)
            '2026-11-11T${h.toString().padLeft(2, '0')}:00',
        ],
        // 10 degrees before noon, 20 from noon on.
        'apparent_temperature': [for (var h = 0; h < 24; h++) h < 12 ? 10 : 20],
        'precipitation_probability': [
          for (var h = 0; h < 24; h++) h == 22 ? 90 : 0,
        ],
      },
    };

    test('averages the hours from now until 20:00', () {
      final w = Weather.fromOpenMeteo(forecast(), DateTime(2026, 11, 11, 8));
      // 08-11 at 10 degrees (4 hours), 12-20 at 20 degrees (9 hours).
      expect(w.feelsLike, closeTo((4 * 10 + 9 * 20) / 13, 0.001));
      expect(w.windy, isTrue);
      expect(w.rain, isFalse, reason: 'rain at 22:00 is after she is home');
      expect(w.describe(), '17° and windy · a light-jacket day');
    });

    test('late at night falls back to the current reading', () {
      final w = Weather.fromOpenMeteo(forecast(), DateTime(2026, 11, 11, 23));
      expect(w.feelsLike, 5.0);
    });
  });

  group('outfit engine', () {
    test('needs a dress or a top with a bottom', () {
      expect(suggestOutfits([item('t', Category.top)], req()), isEmpty);
      expect(
        suggestOutfits([
          item('t', Category.top),
          item('b', Category.bottom),
        ], req()),
        hasLength(1),
      );
      expect(suggestOutfits([item('d', Category.dress)], req()), hasLength(1));
    });

    test('cold days add the warm coat, hot days add none', () {
      final closet = [
        item('t', Category.top),
        item('b', Category.bottom),
        item('light', Category.outerwear, warmth: Warmth.light),
        item('coat', Category.outerwear, warmth: Warmth.warm),
      ];
      final freezing = suggestOutfits(closet, req(band: Band.freezing)).first;
      expect(freezing.outerwear!.id, 'coat');
      final mild = suggestOutfits(closet, req(band: Band.mild)).first;
      expect(mild.outerwear!.id, 'light');
      final hot = suggestOutfits(closet, req(band: Band.hot)).first;
      expect(hot.outerwear, isNull);
    });

    test('rain adds a layer even on a warm day', () {
      final closet = [
        item('t', Category.top),
        item('b', Category.bottom),
        item('o', Category.outerwear, warmth: Warmth.light),
      ];
      expect(
        suggestOutfits(
          closet,
          req(band: Band.warm, rain: true),
        ).first.outerwear,
        isNotNull,
      );
    });

    test('says so when it is cold and she owns no outer layer', () {
      final closet = [item('t', Category.top), item('b', Category.bottom)];
      final r = req(band: Band.freezing);
      final o = suggestOutfits(closet, r).first;
      expect(o.missingOuter, isTrue);
      expect(stylingLine(o, r), contains('no outer layer'));
    });

    test('the occasion picks the right level of dressiness', () {
      final closet = [
        item('casual', Category.top),
        item('dressy', Category.top, formality: Formality.dressy),
        item('b', Category.bottom, formality: Formality.smart),
      ];
      expect(
        suggestOutfits(closet, req(occasion: Occasion.party)).first.top!.id,
        'dressy',
      );
      expect(
        suggestOutfits(closet, req(occasion: Occasion.home)).first.top!.id,
        'casual',
      );
    });

    test('mood and palette steer the colour', () {
      final closet = [
        item('black', Category.top, color: 0xFF1A1A1A),
        item('red', Category.top, color: 0xFFD0202A),
        item('tint', Category.top, color: 0xFFF2D5D8),
        item('b', Category.bottom),
      ];
      String top(Mood m, [PaletteChoice? p]) =>
          suggestOutfits(closet, req(mood: m, palette: p)).first.top!.id;
      expect(top(Mood.powerful), 'black');
      expect(top(Mood.bold), 'red');
      expect(top(Mood.soft), 'tint');
      expect(top(Mood.calm, PaletteChoice.brights), 'red');
    });

    test('alternatives lead with different pieces', () {
      final closet = [
        for (var i = 0; i < 3; i++) item('t$i', Category.top),
        for (var i = 0; i < 3; i++) item('b$i', Category.bottom),
      ];
      final outfits = suggestOutfits(closet, req());
      expect(outfits, hasLength(3));
      expect(outfits.map((o) => o.top!.id).toSet(), hasLength(3));
      expect(outfits.map((o) => o.bottom!.id).toSet(), hasLength(3));
    });

    test('clashing colours lose to a neutral pairing', () {
      final closet = [
        item('red', Category.top, color: 0xFFD0202A),
        item('green', Category.bottom, color: 0xFF20B040),
        item('grey', Category.bottom),
      ];
      expect(suggestOutfits(closet, req()).first.bottom!.id, 'grey');
    });

    test('the same inputs always give the same outfit', () {
      final closet = [
        for (var i = 0; i < 4; i++) item('t$i', Category.top),
        for (var i = 0; i < 4; i++) item('b$i', Category.bottom),
      ];
      List<String> ids() => [
        for (final o in suggestOutfits(closet, req()))
          ...o.pieces.map((p) => p.id),
      ];
      expect(ids(), ids());
    });
  });
}

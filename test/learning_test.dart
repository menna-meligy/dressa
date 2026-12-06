import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/engine/outfit_engine.dart';
import 'package:dressa/engine/style_profile.dart';
import 'package:dressa/state/check_in.dart';
import 'package:dressa/state/style_state.dart';
import 'package:dressa/theme/mood.dart';
import 'package:dressa/weather/weather.dart';

ClosetItem item(String id, Category c, {int color = 0xFF808080}) => ClosetItem(
  id: id,
  category: c,
  warmth: Warmth.medium,
  formality: Formality.casual,
  color: color,
  createdAt: DateTime(2026),
);

const r = OutfitRequest(
  mood: Mood.calm,
  occasion: Occasion.casual,
  band: Band.mild,
);

final closet = [
  item('t1', Category.top),
  item('t2', Category.top),
  item('b1', Category.bottom),
  item('b2', Category.bottom),
];

void main() {
  test('with nothing learned, the first pieces lead', () {
    final o = suggestOutfits(closet, r).first;
    expect([o.top!.id, o.bottom!.id], ['t1', 'b1']);
  });

  test('wearing a look makes it the first suggestion next time', () {
    final liked = suggestOutfits(
      closet,
      r,
    ).firstWhere((o) => o.top!.id == 't2');
    final profile = const StyleProfile().learned(
      pieces: liked.pieces,
      top: liked.top,
      bottom: liked.bottom,
      mood: Mood.calm,
      strength: StyleProfile.wore,
    );
    final o = suggestOutfits(closet, r, profile: profile).first;
    expect([o.top!.id, o.bottom!.id], [liked.top!.id, liked.bottom!.id]);
  });

  test('skipping the same look repeatedly moves it off the top', () {
    final first = suggestOutfits(closet, r).first;
    var profile = const StyleProfile();
    for (var i = 0; i < 3; i++) {
      profile = profile.learned(
        pieces: first.pieces,
        top: first.top,
        bottom: first.bottom,
        mood: Mood.calm,
        strength: StyleProfile.skipped,
      );
    }
    final o = suggestOutfits(closet, r, profile: profile).first;
    expect(o.top!.id, isNot(first.top!.id));
    expect(o.bottom!.id, isNot(first.bottom!.id));
  });

  test('a skip teaches less than a wear', () {
    final o = suggestOutfits(closet, r).first;
    double weight(double strength) => const StyleProfile()
        .learned(pieces: o.pieces, mood: Mood.calm, strength: strength)
        .weights['item:t1']!;
    expect(weight(StyleProfile.wore), greaterThan(0));
    expect(weight(StyleProfile.skipped), lessThan(0));
    expect(
      weight(StyleProfile.skipped).abs(),
      lessThan(weight(StyleProfile.wore)),
    );
  });

  test('what is learned in one mood stays mostly in that mood', () {
    final o = suggestOutfits(closet, r).first;
    final p = const StyleProfile().learned(
      pieces: o.pieces,
      mood: Mood.calm,
      strength: StyleProfile.wore,
    );
    expect(
      p.itemBonus(closet[0], Mood.calm),
      greaterThan(p.itemBonus(closet[0], Mood.bold)),
    );
    expect(p.itemBonus(closet[0], Mood.bold), greaterThan(0));
  });

  test('a colour liked in a mood carries to a new piece of that colour', () {
    final red = item('red', Category.top, color: 0xFFD0202A);
    final p = const StyleProfile().learned(
      pieces: [red],
      mood: Mood.bold,
      strength: StyleProfile.wore,
    );
    final newRed = item('new', Category.dress, color: 0xFFC8242E);
    final newBlue = item('blue', Category.dress, color: 0xFF2040C0);
    expect(p.itemBonus(newRed, Mood.bold), greaterThan(0));
    expect(p.itemBonus(newBlue, Mood.bold), 0);
  });

  test('weights stop growing at the limit', () {
    var p = const StyleProfile();
    for (var i = 0; i < 50; i++) {
      p = p.learned(pieces: [closet[0]], mood: Mood.calm, strength: 1);
    }
    expect(p.weights.values.every((w) => w <= StyleProfile.limit), isTrue);
  });

  test('yesterday\'s outfit is not offered first today', () {
    final o = suggestOutfits(closet, r, recentlyWorn: {'t1', 'b1'}).first;
    expect([o.top!.id, o.bottom!.id], ['t2', 'b2']);
  });

  test('wearing is logged for the day and survives a restart', () async {
    final store = MemoryStyleStore();
    ProviderContainer open() => ProviderContainer(
      overrides: [styleStoreProvider.overrideWithValue(store)],
    );
    final day = DateTime(2026, 11, 11);
    final outfit = suggestOutfits(closet, r).first;

    final first = open();
    await first.read(styleProvider.notifier).wore(outfit, Mood.calm, day);
    await first.read(styleProvider.notifier).skipped(outfit, Mood.calm);
    first.dispose();

    final second = open();
    addTearDown(second.dispose);
    final state = second.read(styleProvider);
    expect(state.wornOn(day), ['t1', 'b1']);
    expect(state.wornOn(DateTime(2026, 11, 12)), isNull);
    expect(state.recentlyWorn(DateTime(2026, 11, 12)), {'t1', 'b1'});
    expect(state.recentlyWorn(DateTime(2026, 11, 14)), isEmpty);
    expect(state.profile.weights['item:t1'], closeTo(0.4 - 0.12, 1e-9));
  });
}

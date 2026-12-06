import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/engine/cycle.dart';
import 'package:dressa/engine/outfit_engine.dart';
import 'package:dressa/engine/style_profile.dart';
import 'package:dressa/state/check_in.dart';
import 'package:dressa/state/cycle_state.dart';
import 'package:dressa/theme/mood.dart';
import 'package:dressa/weather/weather.dart';

final start = DateTime(2026, 11, 1);
CycleSettings on({int length = 28}) =>
    CycleSettings(enabled: true, lastPeriodStart: start, cycleLength: length);
DateTime day(int n) => start.add(Duration(days: n - 1));

ClosetItem item(String id, Category c, {int color = 0xFF808080}) => ClosetItem(
  id: id,
  category: c,
  warmth: Warmth.medium,
  formality: Formality.casual,
  color: color,
  createdAt: DateTime(2026),
);

void main() {
  test('off by default, and gives no phase', () {
    expect(const CycleSettings().enabled, isFalse);
    expect(const CycleSettings().phaseOn(start), isNull);
    expect(
      CycleSettings(lastPeriodStart: start).phaseOn(start),
      isNull,
      reason: 'a date alone does not turn it on',
    );
    expect(const CycleSettings(enabled: true).phaseOn(start), isNull);
  });

  test('phases across a 28-day cycle', () {
    final s = on();
    expect(s.dayOn(day(1)), 1);
    expect(s.phaseOn(day(1)), CyclePhase.menstrual);
    expect(s.phaseOn(day(5)), CyclePhase.menstrual);
    expect(s.phaseOn(day(6)), CyclePhase.follicular);
    expect(s.phaseOn(day(12)), CyclePhase.follicular);
    expect(s.phaseOn(day(13)), CyclePhase.ovulatory);
    expect(s.phaseOn(day(15)), CyclePhase.ovulatory);
    expect(s.phaseOn(day(16)), CyclePhase.luteal);
    expect(s.phaseOn(day(28)), CyclePhase.luteal);
  });

  test('wraps into the next cycle if the date is not updated', () {
    expect(on().dayOn(day(29)), 1);
    expect(on().phaseOn(day(29)), CyclePhase.menstrual);
  });

  test('a longer cycle moves the estimated ovulation later', () {
    expect(on(length: 35).phaseOn(day(15)), CyclePhase.follicular);
    expect(on(length: 35).phaseOn(day(21)), CyclePhase.ovulatory);
  });

  test('a start date in the future gives no phase', () {
    expect(on().phaseOn(start.subtract(const Duration(days: 1))), isNull);
  });

  test('cycle length is kept within 21 to 40 days', () {
    expect(on().copyWith(cycleLength: 10).cycleLength, 21);
    expect(on().copyWith(cycleLength: 99).cycleLength, 40);
  });

  test('settings survive being saved and read back', () {
    final back = CycleSettings.fromJson(on(length: 31).toJson());
    expect(back.enabled, isTrue);
    expect(back.lastPeriodStart, start);
    expect(back.cycleLength, 31);
  });

  test('every leaning is small enough not to override a mood', () {
    for (final phase in CyclePhase.values) {
      expect(cycleLeaning(phase).values.every((w) => w <= 0.5), isTrue);
    }
    expect(cycleLeaning(null), isEmpty);
  });

  group('effect on outfits', () {
    final closet = [
      item('grey', Category.top),
      item('black', Category.top, color: 0xFF151515),
      item('coral', Category.top, color: 0xFFE8705A),
      item('b', Category.bottom),
    ];
    String top(Mood mood, CyclePhase? phase) => suggestOutfits(
      closet,
      OutfitRequest(mood: mood, occasion: Occasion.casual, band: Band.mild),
      profile: const StyleProfile().withSeed(cycleLeaning(phase)),
    ).first.top!.id;

    test('with no mood pull, the phase tips the colour', () {
      expect(top(Mood.lowEffort, null), 'grey');
      expect(top(Mood.lowEffort, CyclePhase.menstrual), 'black');
      expect(top(Mood.lowEffort, CyclePhase.follicular), 'coral');
    });

    test('the mood she picked still wins over the phase', () {
      expect(top(Mood.powerful, CyclePhase.follicular), 'black');
      expect(top(Mood.bold, CyclePhase.menstrual), 'coral');
    });
  });

  test('turning it off erases the stored date', () async {
    final store = MemoryCycleStore();
    final container = ProviderContainer(
      overrides: [cycleStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final n = container.read(cycleProvider.notifier);

    await n.setEnabled(true);
    await n.setLastPeriodStart(start);
    await n.setCycleLength(30);
    expect(store.load().lastPeriodStart, start);
    expect(store.load().cycleLength, 30);

    await n.setEnabled(false);
    expect(container.read(cycleProvider).lastPeriodStart, isNull);
    expect(store.load().lastPeriodStart, isNull);
    expect(store.load().enabled, isFalse);
  });

  test('merging weight maps adds matching keys', () {
    expect(
      mergeWeights([
        {'a': 0.4, 'b': 0.1},
        {'a': 0.3},
      ]),
      {'a': closeTo(0.7, 1e-9), 'b': 0.1},
    );
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/l10n/strings.dart';
import 'package:dressa/state/check_in.dart';
import 'package:dressa/theme/mood.dart';

void main() {
  dayTests();
  test('check-in needs a mood and an occasion before it can finish', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final n = container.read(checkInProvider.notifier);

    n.finish();
    expect(container.read(checkInProvider).done, isFalse);

    n.setMood(Mood.soft);
    n.finish();
    expect(container.read(checkInProvider).done, isFalse);

    n.setOccasion(Occasion.work);
    n.finish();
    final done = container.read(checkInProvider);
    expect(done.done, isTrue);
    expect(done.palette, isNull, reason: 'palette is optional');
  });

  test('reopening keeps the previous answers', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final n = container.read(checkInProvider.notifier)
      ..setMood(Mood.bold)
      ..setOccasion(Occasion.party)
      ..setPalette(PaletteChoice.darks)
      ..finish();
    n.reopen();
    final s = container.read(checkInProvider);
    expect(s.done, isFalse);
    expect(s.mood, Mood.bold);
    expect(s.occasion, Occasion.party);
    expect(s.palette, PaletteChoice.darks);
  });

  test('greeting follows the time of day', () {
    const s = SEn();
    expect(s.greeting(DateTime(2026, 11, 11, 8), 'Sara'), 'Good morning, Sara');
    expect(s.greeting(DateTime(2026, 11, 11, 14), ''), 'Good afternoon');
    expect(
      s.greeting(DateTime(2026, 11, 11, 21), 'Sara'),
      'Good evening, Sara',
    );
    expect(s.dateLine(DateTime(2026, 11, 11)), 'Wednesday 11 November');
  });
}

// Appended: day handling.
void dayTests() {
  test('answers expire on a new day and not before', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final n = container.read(checkInProvider.notifier)
      ..setMood(Mood.soft)
      ..setOccasion(Occasion.work);

    expect(
      n.expireIfStale(DateTime(2026, 11, 12, 9)),
      isFalse,
      reason: 'nothing finished yet',
    );
    n.finish(DateTime(2026, 11, 11, 8));
    expect(n.expireIfStale(DateTime(2026, 11, 11, 23, 59)), isFalse);
    expect(container.read(checkInProvider).done, isTrue);

    expect(n.expireIfStale(DateTime(2026, 11, 12, 0, 1)), isTrue);
    final s = container.read(checkInProvider);
    expect(s.done, isFalse);
    expect(s.mood, isNull, reason: 'a new day starts from scratch');
  });
}

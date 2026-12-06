import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/strings.dart';
import '../notify/morning_scheduler.dart';
import '../notify/morning_sync.dart';
import '../notify/notify_settings.dart';

/// The morning message on the Your style page: on or off, at what time,
/// and which days are workdays. Off by default; the phone asks for
/// permission when she turns it on.
class MorningSection extends ConsumerWidget {
  const MorningSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final settings = ref.watch(notifySettingsProvider);
    final notifier = ref.read(notifySettingsProvider.notifier);
    final scheduler = ref.watch(morningSchedulerProvider);
    final strings = context.s;

    Future<void> apply(NotifySettings next) async {
      await notifier.set(next);
      await ref.read(morningSyncProvider)(strings);
    }

    Future<void> toggle(bool on) async {
      if (on) {
        final messenger = ScaffoldMessenger.of(context);
        if (!await scheduler.requestPermission()) {
          messenger.showSnackBar(
            SnackBar(content: Text(strings.morningDenied)),
          );
          return;
        }
      }
      await apply(settings.copyWith(enabled: on));
    }

    Future<void> pickTime() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: settings.hour, minute: settings.minute),
      );
      if (picked != null) {
        await apply(settings.copyWith(hour: picked.hour, minute: picked.minute));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(strings.morningTitle, style: t.headlineSmall)),
            if (scheduler.supported)
              Switch(
                key: const Key('morning-switch'),
                value: settings.enabled,
                onChanged: toggle,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(strings.morningIntro, style: t.bodyMedium),
        if (!scheduler.supported) ...[
          const SizedBox(height: 6),
          Text(strings.morningPhoneOnly, style: t.bodySmall),
        ],
        if (scheduler.supported && settings.enabled) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(strings.morningTime, style: t.titleSmall)),
              TextButton(
                onPressed: pickTime,
                child: Text(
                  TimeOfDay(
                    hour: settings.hour,
                    minute: settings.minute,
                  ).format(context),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Text(strings.workdaysLabel, style: t.titleSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var d = 1; d <= 7; d++)
              ChoiceChip(
                label: Text(strings.weekdayShort(d)),
                selected: settings.workdays.contains(d),
                onSelected: (on) => apply(
                  settings.copyWith(
                    workdays: {
                      for (final w in settings.workdays)
                        if (w != d) w,
                      if (on) d,
                    },
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/cycle.dart';
import '../state/cycle_state.dart';
import '../theme/app_colors.dart';
import '../l10n/strings.dart';

/// The opt-in cycle section on the Your style page. Off by default.
class CycleSection extends ConsumerWidget {
  const CycleSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final settings = ref.watch(cycleProvider);
    final notifier = ref.read(cycleProvider.notifier);
    final today = DateTime.now();
    final start = settings.lastPeriodStart;
    final phase = settings.phaseOn(today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(context.s.cycleTitle, style: t.headlineSmall)),
            Switch(value: settings.enabled, onChanged: notifier.setEnabled),
          ],
        ),
        const SizedBox(height: 6),
        Text(context.s.cycleIntro, style: t.bodyMedium),
        if (settings.enabled) ...[
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.s.lastPeriod, style: t.titleSmall),
                    Text(
                      start == null
                          ? context.s.notSet
                          : context.s.shortDate(start),
                      style: t.bodyMedium,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: start ?? today,
                    firstDate: today.subtract(const Duration(days: 90)),
                    lastDate: today,
                  );
                  if (picked != null) await notifier.setLastPeriodStart(picked);
                },
                child: Text(context.s.chooseDate),
              ),
              TextButton(
                onPressed: () => notifier.setLastPeriodStart(today),
                child: Text(context.s.today),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(context.s.cycleLength, style: t.titleSmall)),
              IconButton(
                tooltip: context.s.shorter,
                onPressed: settings.cycleLength > CycleSettings.minCycle
                    ? () => notifier.setCycleLength(settings.cycleLength - 1)
                    : null,
                icon: const Icon(Icons.remove, size: 18),
              ),
              Text(context.s.days(settings.cycleLength), style: t.bodyLarge),
              IconButton(
                tooltip: context.s.longer,
                onPressed: settings.cycleLength < CycleSettings.maxCycle
                    ? () => notifier.setCycleLength(settings.cycleLength + 1)
                    : null,
                icon: const Icon(Icons.add, size: 18),
              ),
            ],
          ),
          if (phase != null) ...[
            const SizedBox(height: 12),
            Text(
              context.s.cycleEstimate(phase, settings.dayOn(today)!),
              style: t.titleLarge,
            ),
          ],
          const SizedBox(height: 12),
          Text(
            context.s.cycleDisclaimer,
            style: t.bodySmall!.copyWith(color: c.inkFaint),
          ),
        ],
      ],
    );
  }
}

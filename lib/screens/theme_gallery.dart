import 'package:flutter/material.dart';

import '../theme/mood.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/hanger.dart';
import '../widgets/wordmark.dart';

/// A living style guide: every token and themed component on one screen.
/// Tapping a mood re-tints the whole app.
class ThemeGallery extends StatelessWidget {
  const ThemeGallery({super.key, required this.mood, required this.onMood});

  final Mood? mood;
  final ValueChanged<Mood?> onMood;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppMetrics.gutter),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Wordmark(size: 22),
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.hairline),
                  ),
                  child: Text(
                    'M',
                    style: t.labelMedium!.copyWith(color: primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            const Center(child: Wordmark(size: 44)),
            const SizedBox(height: 40),

            Text('Good morning, Sara', style: t.headlineLarge),
            const SizedBox(height: 4),
            Text('14° and windy · a layers day', style: t.bodyMedium),
            const SizedBox(height: 32),

            _Section(
              'Mood',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in Mood.values)
                    ChoiceChip(
                      label: Text(m.label),
                      selected: mood == m,
                      onSelected: (on) => onMood(on ? m : null),
                    ),
                ],
              ),
            ),

            _Section(
              'Card and styling line',
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Soft power for a windy Tuesday. The coat does the '
                        'work, the knit keeps it gentle.',
                        style: t.titleLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            _Section(
              'Buttons',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () {},
                          child: const Text('Wearing this'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {},
                          child: const Text('Show another'),
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {},
                    child: const Text('Skip for now'),
                  ),
                ],
              ),
            ),

            const _Section('Rail', child: EmptyRail(hangers: 4)),

            _Section(
              'Colours',
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _Swatch('Linen', c.paper),
                  _Swatch('Porcelain', c.surface),
                  _Swatch('Ink', c.ink),
                  _Swatch('Mulberry', c.accent),
                  _Swatch('Blush', c.tint),
                  _Swatch('Gold', c.metal),
                ],
              ),
            ),

            _Section(
              'Type',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Display', style: t.displayMedium),
                  Text('Headline', style: t.headlineMedium),
                  Text('Styling line, in italic', style: t.titleLarge),
                  const SizedBox(height: 6),
                  Text('Title for lists and sheets', style: t.titleMedium),
                  Text('Body text for longer reading.', style: t.bodyLarge),
                  Text('Supporting text and captions.', style: t.bodyMedium),
                  const SizedBox(height: 6),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        'صباح الخير، ماذا نرتدي اليوم؟',
                        style: t.titleMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.checkroom_outlined),
            label: 'Closet',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            label: 'Mirror',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            label: 'Wishlist',
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium!
                .copyWith(color: context.colors.inkFaint),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: context.colors.hairline),
          ),
        ),
        const SizedBox(height: 4),
        Text(name, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

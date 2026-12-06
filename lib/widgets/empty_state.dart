import 'package:flutter/material.dart';

import 'hanger.dart';

/// An invitation shown where content will live: a rail of empty hangers,
/// a serif headline, one line of explanation and an optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const EmptyRail(hangers: 4),
        const SizedBox(height: 28),
        Text(title, style: t.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(body, style: t.bodyMedium, textAlign: TextAlign.center),
        if (actionLabel != null) ...[
          const SizedBox(height: 24),
          FilledButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    );
  }
}

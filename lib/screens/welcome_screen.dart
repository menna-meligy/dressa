import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/profile_state.dart';
import '../theme/app_theme.dart';
import '../widgets/wordmark.dart';
import '../l10n/strings.dart';

/// First run: the wordmark and one question.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _continue() => ref.read(profileProvider.notifier).setName(_name.text);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppMetrics.gutter),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Wordmark(size: 56),
                const SizedBox(height: 40),
                Text(
                  context.s.tagline,
                  style: t.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                Text(context.s.askName, style: t.headlineSmall),
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  style: t.headlineMedium,
                  decoration: InputDecoration(
                    hintText: context.s.firstNameHint,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _continue(),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _name.text.trim().isEmpty ? null : _continue,
                  child: Text(context.s.openWardrobe),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

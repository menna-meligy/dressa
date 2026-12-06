import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_shell.dart';
import 'brand.dart';
import 'closet/add_piece.dart';
import 'closet/closet_state.dart';
import 'closet/photo_drop.dart';
import 'l10n/strings.dart';
import 'closet/closet_store.dart';
import 'state/check_in.dart';
import 'state/cycle_state.dart';
import 'state/inspiration_state.dart';
import 'state/profile_state.dart';
import 'screens/welcome_screen.dart';
import 'state/style_state.dart';
import 'theme/app_colors.dart';
import 'trips/trip.dart';
import 'theme/app_theme.dart';

/// Lets a photo dropped or pasted anywhere start the add-a-piece flow.
final appNavigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The mirror's body tracking assumes the phone is held upright.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final store = await HiveClosetStore.open();
  final style = await HiveStyleStore.open();
  final inspiration = await HiveInspirationStore.open();
  final cycle = await HiveCycleStore.open();
  final profile = await HiveProfileStore.open();
  final trips = await HiveTripStore.open();
  listenForDroppedPhotos((bytes) {
    final context = appNavigator.currentContext;
    // Only once she is past the welcome screen and has a closet.
    if (context == null || profile.name() == null) return;
    addPieceFromBytes(context, bytes);
  });
  runApp(
    ProviderScope(
      overrides: [
        closetStoreProvider.overrideWithValue(store),
        styleStoreProvider.overrideWithValue(style),
        inspirationStoreProvider.overrideWithValue(inspiration),
        cycleStoreProvider.overrideWithValue(cycle),
        profileStoreProvider.overrideWithValue(profile),
        tripStoreProvider.overrideWithValue(trips),
      ],
      child: const DressaApp(),
    ),
  );
}

class DressaApp extends ConsumerWidget {
  const DressaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only the mood is watched here, so the theme rebuilds when the mood
    // changes and not on every other check-in answer.
    final mood = ref.watch(checkInProvider.select((c) => c.mood));
    final language = ref.watch(languageProvider);
    return MaterialApp(
      navigatorKey: appNavigator,
      title: Brand.name,
      // Her chosen language, or the phone's. Arabic lays out right to left.
      locale: language == null ? null : Locale(language),
      supportedLocales: S.supportedLocales,
      localizationsDelegates: const [
        S.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(mood: mood),
      // On a wide screen (a browser, a tablet) the app keeps a phone's
      // width and sits centred, instead of stretching edge to edge.
      builder: (context, child) => ColoredBox(
        color: AppColors.light.hairline,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ClipRect(child: child),
          ),
        ),
      ),
      // First run asks for her name; after that the app opens on Today.
      home: ref.watch(profileProvider) == null
          ? const WelcomeScreen()
          : const AppShell(),
    );
  }
}

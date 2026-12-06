import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'engine/outfit_engine.dart';
import 'l10n/strings.dart';
import 'mirror/mirror_state.dart';
import 'notify/morning_sync.dart';
import 'screens/closet_screen.dart';
import 'screens/mirror_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/shop_screen.dart';
import 'screens/today_screen.dart';
import 'screens/trips_screen.dart';
import 'state/check_in.dart';
import 'weather/weather.dart';

/// The five tabs. An IndexedStack keeps every tab alive, so switching is
/// instant and each tab keeps its scroll position.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  static const today = 0, closet = 1, mirror = 2, trips = 3, shop = 4;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  int _index = AppShell.today;
  DateTime _weatherAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Once the first frame is up, line up the coming mornings' messages.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncMornings());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _syncMornings() {
    if (!mounted) return;
    ref.read(morningSyncProvider)(context.s);
  }

  /// Phones keep apps alive for days. When she comes back to it, a new
  /// day gets fresh questions, old weather is fetched again, and the
  /// morning messages are rewritten from the newer forecast.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final now = DateTime.now();
    final newDay = ref.read(checkInProvider.notifier).expireIfStale(now);
    if (newDay || now.difference(_weatherAt) > const Duration(hours: 1)) {
      _weatherAt = now;
      ref.invalidate(weatherProvider);
      ref.invalidate(weekProvider);
      _syncMornings();
    }
  }

  void _go(int index) => setState(() => _index = index);

  void _openProfile() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
  }

  /// Puts an outfit on in the Mirror and goes there.
  void _tryOn(Outfit outfit) {
    ref
        .read(mirrorProvider.notifier)
        .wearAll(outfit.pieces.map(MirrorPiece.fromCloset));
    _go(AppShell.mirror);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          TodayScreen(
            onOpenCloset: () => _go(AppShell.closet),
            onAvatar: _openProfile,
            onTryOn: _tryOn,
          ),
          const ClosetScreen(),
          // The camera only runs while this tab is showing.
          MirrorScreen(active: _index == AppShell.mirror),
          const TripsScreen(),
          ShopScreen(onTryOn: () => _go(AppShell.mirror)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.wb_sunny_outlined),
            label: context.s.tabToday,
          ),
          NavigationDestination(
            icon: const Icon(Icons.checkroom_outlined),
            label: context.s.tabCloset,
          ),
          NavigationDestination(
            icon: const Icon(Icons.camera_alt_outlined),
            label: context.s.tabMirror,
          ),
          NavigationDestination(
            icon: const Icon(Icons.luggage_outlined),
            label: context.s.tabTrips,
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_bag_outlined),
            label: context.s.tabShop,
          ),
        ],
      ),
    );
  }
}

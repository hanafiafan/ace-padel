import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/widgets/ap_decor.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/haptics.dart';
import 'core/widgets/responsive_container.dart';
import 'core/utils/ui.dart';
import 'store.dart';
import 'services/notification_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/courts_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/bookings_screen.dart';
import 'screens/profile_screen.dart';

/// Selected bottom-nav tab; lets deep screens jump tabs (e.g. ke Bookings).
final tabIndex = ValueNotifier<int>(0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    APHaptics.enabled = (await SharedPreferences.getInstance()).getBool('haptics') ?? true;
  } catch (_) {}
  await initializeDateFormatting('id_ID');
  Intl.defaultLocale = 'id_ID';
  UserStore.instance.restoring = true;
  runApp(const AcePadelApp());
  unawaited(UserStore.instance.restore()); // GET /auth/me, then load data
  unawaited(NotificationService.instance.init()); // push + local notifications (guarded)
}

class AcePadelApp extends StatefulWidget {
  const AcePadelApp({super.key});

  @override
  State<AcePadelApp> createState() => _AcePadelAppState();
}

class _AcePadelAppState extends State<AcePadelApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    CatalogStore.instance.addListener(_onCatalog);
  }

  bool _offlineShown = false;
  void _onCatalog() {
    final off = CatalogStore.instance.isOffline;
    if (off && !_offlineShown) {
      messengerKey.currentState?.showSnackBar(SnackBar(
        content: const Text('Server tidak terjangkau. Menampilkan data lokal (offline).'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        action: SnackBarAction(label: 'Coba lagi', onPressed: () => CatalogStore.instance.loadAll()),
      ));
    }
    _offlineShown = off;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    CatalogStore.instance.removeListener(_onCatalog);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ace Padel',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: buildAceTheme(),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: APColors.navy,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: child ?? const SizedBox.shrink(),
      ),
      home: AnimatedBuilder(
        animation: UserStore.instance,
        builder: (context, _) {
          if (UserStore.instance.restoring) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (!UserStore.instance.canBrowse) return const LoginScreen();
          return const RootNav();
        },
      ),
    );
  }
}

class RootNav extends StatefulWidget {
  const RootNav({super.key});

  @override
  State<RootNav> createState() => _RootNavState();
}

class _RootNavState extends State<RootNav> {
  final _pages = const [
    HomeScreen(),
    CourtsScreen(),
    LeaderboardScreen(),
    BookingsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    tabIndex.addListener(_onTab);
  }

  @override
  void dispose() {
    tabIndex.removeListener(_onTab);
    super.dispose();
  }

  void _onTab() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final index = tabIndex.value;
    return ResponsiveContainer(
      child: Scaffold(
        body: IndexedStack(index: index, children: _pages),
        bottomNavigationBar: AnimatedBuilder(
          animation: BookingStore.instance,
          builder: (context, _) {
            final count = BookingStore.instance.activeBookings.length;
            const calendar = Icon(LucideIcons.calendar);
            final bookings = count > 0
                ? Badge(label: Text('$count'), backgroundColor: APColors.lime, textColor: APColors.onLime, child: calendar)
                : calendar;
            return NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) {
                APHaptics.light();
                tabIndex.value = i;
              },
              destinations: [
                const NavigationDestination(icon: Icon(LucideIcons.house), label: 'Home'),
                const NavigationDestination(icon: APRacketIcon(), label: 'Courts'),
                const NavigationDestination(icon: Icon(LucideIcons.trophy), label: 'Ranking'),
                NavigationDestination(icon: bookings, label: 'Bookings'),
                const NavigationDestination(icon: Icon(LucideIcons.userRound), label: 'Profile'),
              ],
            );
          },
        ),
      ),
    );
  }
}

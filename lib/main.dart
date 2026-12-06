import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'app/config/app_colors.dart';
import 'app/config/app_theme.dart';
import 'core/providers/user_role_provider.dart';
import 'core/services/hive_service.dart';
import 'core/services/notification_service.dart';
import 'core/utils/app_formatters.dart';
import 'core/widgets/profile_menu_sheet.dart';
import 'features/analytics/screens/analytics_screen.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/widgets/auth_gate.dart';
import 'features/dashboard/screens/dashboard_screen.dart';
import 'features/gear_catalog/providers/gear_provider.dart';
import 'features/gear_catalog/screens/catalog_screen.dart';
import 'features/reminders/providers/reminder_provider.dart';
import 'features/reminders/screens/reminders_screen.dart';
import 'features/rentals/providers/rental_provider.dart';
import 'features/rentals/screens/rentals_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Each step is isolated so a native failure on one device never blocks boot.
  bool firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (_) {
    // Firebase stays uninitialized on unsupported platforms (e.g. Linux).
  }

  // Clear any legacy local Hive dummy data so accounts only see Firestore data.
  await HiveService.instance.clearLegacyBoxes();

  try {
    await NotificationService.instance.init();
    await NotificationService.instance.requestPermission();
  } catch (_) {
    // Notifications become no-ops.
  }

  try {
    await initializeDateFormatting('id_ID');
    AppFormatters.markLocaleReady();
  } catch (_) {
    // Falls back to the dependency-free date formatter.
  }

  runApp(OutdoorlyApp(firebaseReady: firebaseReady));
}

class OutdoorlyApp extends StatelessWidget {
  const OutdoorlyApp({super.key, this.firebaseReady = false});

  final bool firebaseReady;

  @override
  Widget build(BuildContext context) {
    final FirebaseFirestore? firestore =
        firebaseReady ? FirebaseFirestore.instance : null;

    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<AuthProvider>(
          create: (BuildContext _) => AuthProvider(
            repository: firebaseReady ? AuthRepositoryImpl() : null,
          ),
        ),
        ChangeNotifierProvider<UserRoleProvider>(
          create: (BuildContext _) => UserRoleProvider(),
        ),
        ChangeNotifierProvider<GearProvider>(
          create: (BuildContext _) => GearProvider(firestore: firestore),
        ),
        ChangeNotifierProvider<ReminderProvider>(
          create: (BuildContext _) => ReminderProvider(firestore: firestore),
        ),
        ChangeNotifierProvider<RentalProvider>(
          create: (BuildContext context) => RentalProvider(
            firestore: firestore,
            gearCatalog: context.read<GearProvider>(),
            reminders: context.read<ReminderProvider>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Outdoorly',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AuthGate(authenticatedChild: AppShell()),
      ),
    );
  }
}

/// Root scaffold: brand header, 5-tab `IndexedStack`, floating dock.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<_TabItem> _tabs = <_TabItem>[
    _TabItem(icon: Icons.home_rounded, label: 'Beranda'),
    _TabItem(icon: Icons.cabin_outlined, label: 'Katalog'),
    _TabItem(icon: Icons.backpack_outlined, label: 'Sewaan'),
    _TabItem(icon: Icons.pie_chart_outline_rounded, label: 'Statistik'),
    _TabItem(icon: Icons.notifications_none_rounded, label: 'Pengingat'),
  ];

  int _index = 0;

  void _go(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  void dispose() {
    // Best-effort flush when the app is torn down.
    HiveService.instance.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: SafeArea(
              bottom: false,
              child: Column(
                children: <Widget>[
                  const _BrandHeader(),
                  Expanded(
                    child: IndexedStack(
                      index: _index,
                      children: <Widget>[
                        DashboardScreen(onOpenCatalog: () => _go(1)),
                        CatalogScreen(onRentalSaved: () => _go(2)),
                        const RentalsScreen(),
                        const AnalyticsScreen(),
                        const RemindersScreen(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14 + bottomInset,
            child: _Dock(tabs: _tabs, currentIndex: _index, onSelect: _go),
          ),
        ],
      ),
    );
  }
}

/// Brand row: gradient logo + wordmark + tagline.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: AppColors.emeraldGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.primaryTeal.withValues(alpha: 0.45),
                  offset: const Offset(0, 8),
                  blurRadius: 16,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: const Icon(
              Icons.landscape_rounded,
              size: 26,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Outdoorly',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    height: 1.1,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Explore more, own less.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: AppColors.mute),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const _ProfileButton(),
        ],
      ),
    );
  }
}

/// Neumorphic avatar button that opens the profile / role switcher sheet.
///
/// The dot tints amber in vendor mode so the active role is visible at a
/// glance, and rebuilds live when [UserRoleProvider] changes.
class _ProfileButton extends StatelessWidget {
  const _ProfileButton();

  @override
  Widget build(BuildContext context) {
    final AuthProvider? auth = context.watch<AuthProvider?>();
    if (auth != null && !auth.isAuthenticated) {
      return Semantics(
        button: true,
        label: 'Sign In',
        child: GestureDetector(
          onTap: () {
            auth.clearError();
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
            );
          },
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              gradient: AppColors.emeraldGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.primaryTeal.withValues(alpha: 0.4),
                  offset: const Offset(0, 6),
                  blurRadius: 12,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.login_rounded, size: 17, color: Colors.white),
                SizedBox(width: 6),
                Text(
                  'Sign In',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bool isVendor = context.watch<UserRoleProvider>().isVendor;

    return Semantics(
      button: true,
      label: 'Profil',
      child: GestureDetector(
        onTap: () => showProfileMenuSheet(context),
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppTheme.smallShadow,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              const Icon(
                Icons.person_outline_rounded,
                size: 22,
                color: AppColors.primaryTeal,
              ),
              Positioned(
                right: -8,
                top: -8,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: isVendor ? AppColors.accentAmber : AppColors.tealBright,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One entry of the bottom dock.
class _TabItem {
  const _TabItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// Floating 5-tab dock (blueprint `.dock`).
class _Dock extends StatelessWidget {
  const _Dock({
    required this.tabs,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<_TabItem> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppTheme.outerShadow,
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < tabs.length; i++)
            Expanded(
              child: _DockItem(
                tab: tabs[i],
                selected: i == currentIndex,
                onTap: () => onSelect(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _TabItem tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.background : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: AppColors.neumorphShadow.withValues(alpha: 0.18),
                      offset: const Offset(2, 2),
                      blurRadius: 5,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                tab.icon,
                size: 20,
                color: selected ? AppColors.primaryTeal : AppColors.mute,
              ),
              const SizedBox(height: 3),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: selected ? AppColors.primaryTeal : AppColors.mute,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

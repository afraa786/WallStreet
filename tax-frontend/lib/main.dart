import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'screens/alerts_screen.dart';
import 'screens/compare_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/learn_screen.dart';
import 'screens/portfolio_screen.dart';
import 'screens/stock_detail_screen.dart';
import 'screens/tax_screen.dart';
import 'screens/settings_screen.dart';
import 'services/alert_watcher.dart';
import 'utils/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: WallStreetApp()));
  scheduleBackgroundAlertChecks();
}

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/',          name: 'dashboard', builder: (_, __) => const DashboardScreen()),
        GoRoute(path: '/tax',       name: 'tax',       builder: (_, __) => const TaxScreen()),
        GoRoute(path: '/portfolio', name: 'portfolio', builder: (_, __) => const PortfolioScreen()),
        GoRoute(path: '/learn',     name: 'learn',     builder: (_, __) => const LearnScreen()),
        GoRoute(path: '/alerts',    name: 'alerts',    builder: (_, __) => const AlertsScreen()),
        GoRoute(path: '/compare',   name: 'compare',   builder: (_, __) => const CompareScreen()),
        GoRoute(path: '/settings',  name: 'settings',  builder: (_, __) => const SettingsScreen()),
      ],
    ),
    GoRoute(
      path: '/stock/:stockId',
      name: 'stock',
      builder: (context, state) => StockDetailScreen(stockId: state.pathParameters['stockId'] ?? ''),
    ),
  ],
);

class WallStreetApp extends StatelessWidget {
  const WallStreetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'WallStreet',
      debugShowCheckedModeBanner: false,
      theme: alphaEdgeTheme,
      routerConfig: _router,
      builder: (context, child) => AlertWatcher(child: child ?? const SizedBox.shrink()),
    );
  }
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  static const _tabs = [
    ('dashboard', '/'),
    ('tax',       '/tax'),
    ('portfolio', '/portfolio'),
    ('learn',     '/learn'),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _indexFor(location);

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: kBorder)),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: currentIndex,
          onTap: (i) => context.goNamed(_tabs[i].$1),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.candlestick_chart_outlined),
                activeIcon: Icon(Icons.candlestick_chart),
                label: 'Markets'),
            BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long),
                label: 'Tax'),
            BottomNavigationBarItem(
                icon: Icon(Icons.account_balance_wallet_outlined),
                activeIcon: Icon(Icons.account_balance_wallet),
                label: 'Portfolio'),
            BottomNavigationBarItem(
                icon: Icon(Icons.play_circle_outline),
                activeIcon: Icon(Icons.play_circle),
                label: 'Learn'),
          ],
        ),
      ),
    );
  }

  int _indexFor(String loc) {
    if (loc.startsWith('/tax'))       return 1;
    if (loc.startsWith('/portfolio')) return 2;
    if (loc.startsWith('/learn'))     return 3;
    return 0;
  }
}

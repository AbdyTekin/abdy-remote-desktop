import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/files/browse_page.dart';
import '../features/files/transfers_page.dart';
import '../features/history/history_page.dart';
import '../features/home/home_page.dart';
import '../features/macros/macro_editor_page.dart';
import '../features/macros/macros_page.dart';
import '../features/macros/restored_page.dart';
import '../features/pairing/manual_page.dart';
import '../features/pairing/scan_page.dart';
import '../features/panel/panel_page.dart';
import '../features/session/gesture_guide.dart';
import '../features/session/session_page.dart';
import '../features/session/shortcut_editor_page.dart';
import '../features/settings/about_page.dart';
import '../features/settings/settings_page.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey(debugLabel: 'root');

/// All pages. The app declares no link that Android could open from outside: pairing and
/// macros always start with a tap inside the app or on its own widget.
GoRouter createRouter({String initialLocation = '/'}) => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: initialLocation,
  // Android passes on a start page that another app may have put into the launch intent.
  overridePlatformDefaultLocation: true,
  routes: [
    GoRoute(path: '/', builder: (_, _) => const HomePage()),
    GoRoute(path: '/pair', builder: (_, _) => const ScanPage()),
    GoRoute(path: '/pair/manual', builder: (_, _) => const ManualPairPage()),
    GoRoute(
      path: '/session/:host',
      builder: (_, state) => SessionPage(
        hostId: state.pathParameters['host']!,
        startWithAirMouse: state.uri.queryParameters['view'] == 'air',
      ),
    ),
    GoRoute(
      path: '/panel/:host',
      builder: (_, state) => PanelPage(hostId: state.pathParameters['host']!),
    ),
    GoRoute(
      path: '/files/:host',
      builder: (_, state) => BrowsePage(hostId: state.pathParameters['host']!),
    ),
    GoRoute(
      path: '/macros/:host',
      builder: (_, state) => MacrosPage(hostId: state.pathParameters['host']!),
    ),
    GoRoute(
      path: '/macros/:host/new',
      builder: (_, state) => MacroEditorPage(hostId: state.pathParameters['host']!),
    ),
    GoRoute(
      path: '/macros/:host/:macro',
      builder: (_, state) => MacroEditorPage(
        hostId: state.pathParameters['host']!,
        macroId: state.pathParameters['macro'],
      ),
    ),
    GoRoute(
      path: '/restored/:host',
      builder: (_, state) => RestoredPage(hostId: state.pathParameters['host']!),
    ),
    GoRoute(
      path: '/shortcuts/:host',
      builder: (_, state) => ShortcutEditorPage(hostId: state.pathParameters['host']!),
    ),
    GoRoute(path: '/transfers', builder: (_, _) => const TransfersPage()),
    GoRoute(
      path: '/history',
      builder: (_, state) => HistoryPage(hostId: state.uri.queryParameters['host']),
    ),
    GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
    GoRoute(path: '/settings/gestures', builder: (_, _) => const GestureGuidePage()),
    GoRoute(path: '/settings/about', builder: (_, _) => const AboutPage()),
  ],
);

/// Navigation (go_router).
///
/// Bottom navigation (sketch page 8) has five tabs: Home, Library,
/// Folders, Playlists, Settings. Search, Player, Bookmarks, folder
/// detail and playlist detail are pushed on top of the shell.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:frame/features/bookmarks/presentation/pages/bookmarks_page.dart';
import 'package:frame/features/folders/presentation/pages/folders_page.dart';
import 'package:frame/features/history/presentation/pages/history_page.dart';
import 'package:frame/features/home/presentation/pages/home_page.dart';
import 'package:frame/features/library/presentation/pages/library_page.dart';
import 'package:frame/features/player/presentation/pages/player_page.dart';
import 'package:frame/features/playlists/presentation/pages/playlist_detail_page.dart';
import 'package:frame/features/playlists/presentation/pages/playlists_page.dart';
import 'package:frame/features/search/presentation/pages/search_page.dart';
import 'package:frame/features/settings/presentation/pages/licenses_page.dart';
import 'package:frame/features/settings/presentation/pages/settings_page.dart';
import 'package:frame/core/router/app_shell.dart';

/// Arguments for the player route (passed via `extra`).
class PlayerArgs {
  const PlayerArgs({required this.videoId, this.queueVideoIds = const <String>[]});

  final String videoId;
  final List<String> queueVideoIds;
}

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter createRouter() {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    debugLogDiagnostics: false,
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (BuildContext context, GoRouterState state,
            StatefulNavigationShell navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/home',
                builder: (BuildContext context, GoRouterState state) =>
                    const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/folders',
                builder: (BuildContext context, GoRouterState state) =>
                    const FoldersPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/library',
        builder: (BuildContext context, GoRouterState state) =>
            const LibraryPage(),
      ),
      GoRoute(
        path: '/playlists',
        builder: (BuildContext context, GoRouterState state) =>
            const PlaylistsPage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsPage(),
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const SearchPage(),
      ),
      GoRoute(
        path: '/player',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final Object? extra = state.extra;
          final PlayerArgs args = extra is PlayerArgs
              ? extra
              : PlayerArgs(
                  videoId: state.uri.queryParameters['videoId'] ?? '',
                );
          return PlayerPage(args: args);
        },
      ),
      GoRoute(
        path: '/history',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const HistoryPage(),
      ),
      GoRoute(
        path: '/bookmarks',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final String? videoId = state.uri.queryParameters['videoId'];
          return BookmarksPage(videoId: videoId);
        },
      ),
      GoRoute(
        path: '/playlist/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          return PlaylistDetailPage(
            playlistId: state.pathParameters['id'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/settings/licenses',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            const LicensesPage(),
      ),
    ],
  );
}

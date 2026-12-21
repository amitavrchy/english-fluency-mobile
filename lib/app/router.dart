import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/screens/account_screens.dart';
import '../ui/screens/missions_screen.dart';
import '../ui/screens/more_screens.dart';
import '../ui/screens/rehearse_screen.dart';
import '../ui/screens/say_screen.dart';
import '../ui/screens/stories_screen.dart';
import '../ui/screens/story_reader_screen.dart';
import '../ui/screens/today_screen.dart';
import '../ui/screens/words_screen.dart';

const _tabs = [
  (path: '/', icon: Icons.today_outlined, selected: Icons.today, label: 'Today'),
  (path: '/say', icon: Icons.chat_bubble_outline, selected: Icons.chat_bubble, label: 'Say it'),
  (path: '/stories', icon: Icons.auto_stories_outlined, selected: Icons.auto_stories, label: 'Stories'),
  (path: '/words', icon: Icons.menu_book_outlined, selected: Icons.menu_book, label: 'Words'),
  (path: '/rehearse', icon: Icons.call_outlined, selected: Icons.call, label: 'Calls'),
];

GoRouter buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/login',
      builder: (_, state) => AuthScreen(signup: false, next: state.uri.queryParameters['next']),
    ),
    GoRoute(
      path: '/signup',
      builder: (_, state) => AuthScreen(signup: true, next: state.uri.queryParameters['next']),
    ),
    GoRoute(path: '/upgrade', builder: (_, _) => const UpgradeScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/', builder: (_, _) => const TodayScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/say', builder: (_, _) => const SayScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/stories', builder: (_, _) => const StoriesScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/words', builder: (_, _) => const WordsScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/rehearse', builder: (_, _) => const RehearseScreen())],
        ),
      ],
    ),
    GoRoute(
      path: '/stories/:id',
      builder: (_, state) => StoryReaderScreen(storyId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/rehearse/:id',
      builder: (_, state) => CallScreen(callId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/grammar/:slug',
      builder: (_, state) => LessonScreen(slug: state.pathParameters['slug']!),
    ),
    GoRoute(path: '/grammar', builder: (_, _) => const GrammarScreen()),
    GoRoute(path: '/missions', builder: (_, _) => const MissionsScreen()),
    GoRoute(path: '/fixes', builder: (_, _) => const FixesScreen()),
    GoRoute(path: '/sounds', builder: (_, _) => const SoundsScreen()),
    GoRoute(path: '/more', builder: (_, _) => const MoreScreen()),
  ],
);

class _Shell extends StatelessWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: shell.currentIndex,
      onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
      destinations: [
        for (final tab in _tabs) NavigationDestination(icon: Icon(tab.icon), selectedIcon: Icon(tab.selected), label: tab.label),
      ],
    ),
  );
}

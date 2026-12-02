import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'components/navbar.dart';
import 'components/navbar_anim.dart';
import 'screens/profile.dart';
import 'screens/home_screen.dart';
import 'screens/friend_screen.dart';
import 'screens/reels_screen.dart';
import 'components/clapperboard.dart';
import 'screens/chat_list.dart';
import 'utils/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const DemoApp());
}

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'UNTALK',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: ThemeData(
            colorSchemeSeed: const Color(0xFFAB1FCA),
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFD1E3E1),
            cardColor: Colors.white,
          ),
          darkTheme: ThemeData(
            colorSchemeSeed: const Color(0xFFAB1FCA),
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF121212),
            cardColor: const Color(0xFF1E1E1E),
          ),
          home: const SplashScreen(),
          routes: {'/home': (context) => const MainShell()},
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  final int _friendRequests = 3;
  final int _notifications = 12;

  final List<Widget> _pages = const [
    HomeScreen(),
    ChatListScreen(),
    Center(child: Text('Search')),
    ReelsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final items = [
      const NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Home',
      ),
      NavItem(
        icon: Icons.people_outline_rounded,
        activeIcon: Icons.people_alt_rounded,
        label: 'Friends',
        badgeCount: _friendRequests,
      ),
      const NavItem(
        icon: Icons.search_outlined,
        activeIcon: Icons.search_rounded,
        label: 'Search',
        scanMotion: true,
      ),
      const NavItem(
        icon: Icons.movie_outlined,
        activeIcon: Icons.movie_rounded,
        label: 'Reels',
      ),
      NavItem(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Menu',
        badgeCount: _notifications,
      ),
    ];

    const NavItem(
      icon: Icons.search_outlined,
      activeIcon: Icons.search_rounded,
      label: 'Search',
      scanMotion: true,
    );
    NavItem(
      // no const here
      icon: Icons.movie_outlined,
      activeIcon: Icons.movie_rounded,
      label: 'Reels',
      iconBuilder: (color, isActive) =>
          ClapperboardIcon(color: color, filled: isActive, play: isActive),
    );

    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: SafeArea(
        top: false,
        child: AnimatedNavTransitionOverlay(
          currentIndex: _index,
          itemCount: items.length,
          child: AppBottomNavBar(
            currentIndex: _index,
            items: items,
            onTap: (i) => setState(() => _index = i),
          ),
        ),
      ),
    );
  }
}

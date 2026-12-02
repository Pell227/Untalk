import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'firebase_options.dart';

import 'components/chat_bird.dart';
import 'components/clapperboard.dart';
import 'components/navbar.dart';
import 'components/navbar_anim.dart';
import 'components/profileIcon.dart';

import 'screens/splash_screen.dart';
import 'screens/profile.dart';
import 'screens/home_screen.dart';
import 'screens/friend_screen.dart';
import 'screens/reels_screen.dart';
import 'screens/chat_list.dart';
import 'screens/search_screen.dart';

import 'models/chat_model.dart';
import 'services/chat_service.dart';
import 'utils/chat_utils.dart';
import 'utils/theme_controller.dart';
import 'utils/settings_util.dart';
import 'models/settings_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseKey = dotenv.env['SUPABASE_ANON_KEY'];

  if (supabaseUrl == null ||
      supabaseUrl.isEmpty ||
      supabaseKey == null ||
      supabaseKey.isEmpty) {
    throw Exception(
      'SUPABASE_URL atau SUPABASE_ANON_KEY belum dikonfigurasi di .env',
    );
  }

  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);

  ChatService.instance.start();

  runApp(const DemoApp());
}

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, _) {
        return ValueListenableBuilder<AppSettings>(
          valueListenable: settingsNotifier, 
          builder: (context, settings, _) {
            return MaterialApp(
              title: 'UNTALK',
              debugShowCheckedModeBanner: false,
              themeMode: mode,
              locale: settings.language == AppLanguage.indonesian
                ? const Locale('id')
                : const Locale('en'),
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
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery (
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(settings.fontScale),
              ),
              child: child ?? const SizedBox.shrink()
            );
          },
          home: const SplashScreen(),
          routes: {'/home': (context) => const MainShell()},
        );
        },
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

  Widget _buildBird(int itemCount) {
    const scale = 0.9;

    final boundaryX = MediaQuery.sizeOf(context).width / itemCount * 4;

    return Positioned(
      left: boundaryX - ChatBird.bodyCenterX * scale,
      bottom: 0,
      child: ValueListenableBuilder<List<ChatModel>>(
        valueListenable: chatsNotifier,
        builder: (context, chats, _) {
          return ChatBird(
            scale: scale,
            unreadCount: unreadMessageCount(chats),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatListScreen()),
              );
            },
            );
        },
      ),
    );
  }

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
      NavItem(
        icon: Icons.movie_outlined,
        activeIcon: Icons.movie_rounded,
        label: 'Reels',
        iconBuilder: (color, isActive) =>
            ClapperboardIcon(color: color, filled: isActive, play: isActive),
      ),
      NavItem(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Menu',
        badgeCount: _notifications,
        iconBuilder: (color, isActive) =>
            ProfileIcon(color: color, filled: isActive, play: isActive),
      ),
    ];

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          IndexedStack(
            index: _index,
            children: [
              const HomeScreen(),
              const FriendsScreen(),
              const SearchScreen(),
              ReelsScreen(isActive: _index == 3),
              const ProfileScreen(),
            ],
          ),
          _buildBird(items.length),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: AnimatedNavTransitionOverlay(
          currentIndex: _index,
          itemCount: items.length,
          child: AppBottomNavBar(
            currentIndex: _index,
            items: items,
            onTap: (i) {
              setState(() {
                _index = i;
              });
            },
          ),
        ),
      ),
    );
  } 
}


import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'firebase_options.dart';

import 'components/navbar.dart';
import 'components/navbar_anim.dart';
import 'components/clapperboard.dart';
import 'components/profileIcon.dart';
import 'components/chat_bird.dart';

import 'screens/splash_screen.dart';
import 'screens/profile.dart';
import 'screens/home_screen.dart';
import 'screens/reels_screen.dart';
import 'screens/chat_list.dart';
import 'screens/search_screen.dart';

import 'models/chat_model.dart';

import 'utils/chat_utils.dart';
import 'utils/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: '.env');

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Supabase
  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];

  if (supabaseUrl == null ||
      supabaseUrl.isEmpty ||
      supabaseAnonKey == null ||
      supabaseAnonKey.isEmpty) {
    throw Exception(
      'SUPABASE_URL atau SUPABASE_ANON_KEY belum dikonfigurasi di .env',
    );
  }

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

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
          routes: {
            '/home': (context) => const MainShell(),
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

  final List<Widget> _pages = const [
    HomeScreen(),
    Center(child: Text('Friends')),
    SearchScreen(),
    ReelsScreen(),
    ProfileScreen(),
  ];

  Widget _buildBird(int itemCount) {
    const scale = 0.9;

    final boundaryX = MediaQuery.sizeOf(context).width / itemCount * 4;

    return Positioned(
      left: boundaryX - ChatBird.bodyCenterX * scale,
      bottom: 0,
      child: ValueListenableBuilder<List<ChatModel>>(
        valueListenable: chatsNotifier,
        builder: (context, chats, _) => ChatBird(
          scale: scale,
          unreadCount: unreadMessageCount(chats),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChatListScreen()),
          ),
          onLongPress: simulateIncomingMessage,
        ),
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
        iconBuilder: (color, isActive) => ProfileIcon(
          color: color,
          filled: isActive,
          play: isActive,
        ),
      ),
    ];

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          IndexedStack(index: _index, children: _pages),
          IndexedStack(
            index: _index,
            children: _pages,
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
            onTap: (i) => setState(() => _index = i),
          ),
        ),
      ),
    );
  }

  Widget _buildBird(int itemCount) {
    const scale = 0.9;

    final boundaryX =
        MediaQuery.sizeOf(context).width / itemCount * 4;

    return Positioned(
      left: boundaryX - ChatBird.bodyCenterX * scale,
      bottom: 0,
      child: ValueListenableBuilder<List<ChatModel>>(
        valueListenable: chatsNotifier,
        builder: (context, chats, _) {
          return ChatBird(
            scale: scale,
            unreadCount: unreadMessageCount(chats),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ChatListScreen(),
              ),
            ),
            onLongPress: simulateIncomingMessage,
          );
        },
      ),
    );
  }
}

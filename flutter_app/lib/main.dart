import 'dart:async';

import 'package:flutter/material.dart';

import 'api.dart';
import 'screens/about_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/contact_screen.dart';
import 'screens/home_screen.dart';
import 'screens/live_tv_screen.dart';
import 'services/player_service.dart';
import 'theme.dart';
import 'widgets/brand_widgets.dart';
import 'widgets/mini_player.dart';

void main() {
  runApp(const IRadioApp());
}

class IRadioApp extends StatelessWidget {
  const IRadioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'iRadio Corporation',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const SplashGate(),
    );
  }
}

/// Short branded splash with the rotating society slogans, like the web preloader.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  static const _slogans = ['🌱 Save Tree', '⚡ Save Energy', '🇮🇳 Save Power of Nation'];
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 900), (timer) {
      setState(() => _index = (_index + 1) % _slogans.length);
    });
    Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, __, ___) => const AppShell(),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020617),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const BrandLogo(size: 108, radius: 30),
            const SizedBox(height: 26),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: Text(
                _slogans[_index],
                key: ValueKey(_index),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'iRadio Corporation',
              style: TextStyle(color: Colors.white54, fontSize: 12.5, letterSpacing: 2),
            ),
          ],
        ),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final ApiClient _api = ApiClient();
  final PlayerService _player = PlayerService();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _api.loadToken();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _openLiveTv() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LiveTvScreen(player: _player)),
    );
  }

  void _openAdmin() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AdminScreen(api: _api)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        api: _api,
        player: _player,
        onBrowse: () => setState(() => _tab = 1),
        onWatch: _openLiveTv,
      ),
      CatalogScreen(api: _api, player: _player),
      const AboutScreen(),
      ContactScreen(api: _api),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const BrandLogo(size: 38, radius: 12),
            const SizedBox(width: 10),
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: Brand.ink),
                children: [
                  TextSpan(text: 'iRadio '),
                  TextSpan(text: 'Corporation', style: TextStyle(color: Brand.orange)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _openLiveTv,
            tooltip: 'Live TV - i Radio 99.9',
            icon: const Icon(Icons.live_tv_rounded),
          ),
          IconButton(
            onPressed: _openAdmin,
            tooltip: 'Admin',
            icon: const Icon(Icons.admin_panel_settings_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _player,
            builder: (context, _) => MiniPlayer(player: _player),
          ),
          NavigationBar(
            selectedIndex: _tab,
            height: 66,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            indicatorColor: Brand.orangeSoft,
            onDestinationSelected: (index) => setState(() => _tab = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded, color: Brand.orange),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.radio_outlined),
                selectedIcon: Icon(Icons.radio_rounded, color: Brand.orange),
                label: 'Catalog',
              ),
              NavigationDestination(
                icon: Icon(Icons.info_outline_rounded),
                selectedIcon: Icon(Icons.info_rounded, color: Brand.orange),
                label: 'About',
              ),
              NavigationDestination(
                icon: Icon(Icons.mail_outline_rounded),
                selectedIcon: Icon(Icons.mail_rounded, color: Brand.orange),
                label: 'Contact',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

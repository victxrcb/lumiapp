import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/card_audio_player.dart';
import '../services/card_usage_storage_service.dart';
import '../services/diary_storage_service.dart';
import 'communication_screen.dart';
import 'diary_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    required this.cardAudioPlayer,
    required this.profile,
    required this.verifyProfilePin,
    required this.onLogout,
    super.key,
  });

  final CardAudioPlayer cardAudioPlayer;
  final UserProfile profile;
  final Future<bool> Function(String pin) verifyProfilePin;
  final Future<void> Function() onLogout;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  final CardUsageStorageService _cardUsageStorageService =
      CardUsageStorageService();
  final DiaryStorageService _diaryStorageService = const DiaryStorageService();

  int _selectedIndex = 0;
  int _profileSession = 0;
  bool _profileLockedForCurrentPause = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _profileLockedForCurrentPause = false;
      return;
    }

    if (_profileLockedForCurrentPause || _selectedIndex != 3 || !mounted) {
      return;
    }

    _profileLockedForCurrentPause = true;
    _closeProtectedRoutes();
    setState(() => _profileSession++);
  }

  void _closeProtectedRoutes() {
    Navigator.maybeOf(
      context,
      rootNavigator: true,
    )?.popUntil((route) => route.isFirst);
  }

  void _selectDestination(int index) {
    if (index == _selectedIndex) return;

    final isLeavingProfile = _selectedIndex == 3 && index != 3;
    if (isLeavingProfile) {
      _closeProtectedRoutes();
    }

    setState(() {
      if (isLeavingProfile) {
        _profileSession++;
      }
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      HomeScreen(
        cardAudioPlayer: widget.cardAudioPlayer,
        cardUsageStorageService: _cardUsageStorageService,
      ),
      BodyScreen(gender: widget.profile.gender),
      DiaryScreen(storageService: _diaryStorageService),
      ProfileScreen(
        key: ValueKey('profile-session-$_profileSession'),
        cardUsageStorageService: _cardUsageStorageService,
        diaryStorageService: _diaryStorageService,
        profile: widget.profile,
        verifyPin: widget.verifyProfilePin,
        onLogout: widget.onLogout,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          for (var index = 0; index < screens.length; index++)
            TickerMode(enabled: index == _selectedIndex, child: screens[index]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectDestination,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Início',
            tooltip: 'Abrir início',
          ),
          NavigationDestination(
            icon: Icon(Icons.accessibility_new_outlined),
            selectedIcon: Icon(Icons.accessibility_new_rounded),
            label: 'Corpo',
            tooltip: 'Abrir corpo',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Diário',
            tooltip: 'Abrir diário',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
            tooltip: 'Abrir perfil',
          ),
        ],
      ),
    );
  }
}

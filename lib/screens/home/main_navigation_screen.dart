import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/bookshelf_service.dart';
import '../../services/notification_service.dart';
import '../bookshelf/bookshelf_screen.dart';
import '../profile/profile_screen.dart';
import 'search_screen.dart';

/// Estrutura principal com barra de navegação inferior entre as telas do app.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({
    super.key,
    required this.currentUser,
    this.authService = const AuthService(),
    this.bookshelfService = const BookshelfService(),
    this.notificationService = const NotificationService(),
  });

  final AuthUser currentUser;
  final AuthService authService;
  final BookshelfService bookshelfService;
  final NotificationService notificationService;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  int _notificationRevision = 0;

  StreamSubscription<NotificationMessageData>? _foregroundSubscription;
  StreamSubscription<NotificationMessageData>? _openedAppSubscription;

  static const _titles = ['Próxima Página', 'Minha estante', 'Perfil'];

  @override
  void initState() {
    super.initState();
    _foregroundSubscription = widget.notificationService.onForegroundMessage
        .listen(_handleForegroundMessage);
    _openedAppSubscription = widget.notificationService.onNotificationOpenedApp
        .listen(_handleOpenedNotification);
    _setupNotifications();
  }

  @override
  void dispose() {
    _foregroundSubscription?.cancel();
    _openedAppSubscription?.cancel();
    super.dispose();
  }

  Future<void> _setupNotifications() async {
    try {
      final status = await widget.notificationService.getPermissionStatus();
      if (!mounted) {
        return;
      }

      if (status == NotificationPermissionState.notDetermined) {
        await widget.notificationService.requestPermission();
        if (!mounted) {
          return;
        }
      }

      setState(() {
        _notificationRevision++;
      });

      final initialMessage = await widget.notificationService
          .getInitialNotification();
      if (!mounted || initialMessage == null) {
        return;
      }
      _handleOpenedNotification(initialMessage);
    } on NotificationException {
      // Mantém a navegação principal utilizável mesmo se o FCM falhar na inicialização.
    }
  }

  void _handleForegroundMessage(NotificationMessageData message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message.displayText),
          duration: const Duration(seconds: 5),
        ),
      );
  }

  void _handleOpenedNotification(NotificationMessageData message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _selectedIndex = 0;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Notificação aberta: ${message.displayText}'),
          duration: const Duration(seconds: 5),
        ),
      );
  }

  void _selectTab(int index) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      SearchScreen(
        userId: widget.currentUser.uid,
        bookshelfService: widget.bookshelfService,
      ),
      BookshelfScreen(
        userId: widget.currentUser.uid,
        bookshelfService: widget.bookshelfService,
        onGoToSearch: () => _selectTab(0),
      ),
      ProfileScreen(
        currentUser: widget.currentUser,
        authService: widget.authService,
        notificationService: widget.notificationService,
        notificationRevision: _notificationRevision,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(_titles[_selectedIndex])),
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Pesquisar',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks),
            label: 'Minha estante',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'screens/auth/login_screen.dart';
import 'screens/home/main_navigation_screen.dart';
import 'services/auth_service.dart';
import 'services/bookshelf_service.dart';
import 'services/notification_service.dart';
import 'widgets/error_view.dart';

/// Widget raiz que configura o tema visual e a proteção por autenticação.
class ProximaPaginaApp extends StatelessWidget {
  const ProximaPaginaApp({
    super.key,
    this.authService = const AuthService(),
    this.bookshelfService = const BookshelfService(),
    this.notificationService = const NotificationService(),
  });

  final AuthService authService;
  final BookshelfService bookshelfService;
  final NotificationService notificationService;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2B5B52),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'Próxima Página',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFFAF7F2),
        appBarTheme: AppBarTheme(
          centerTitle: false,
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSurface,
          elevation: 0,
          scrolledUnderElevation: 1,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: colorScheme.primaryContainer,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        ),
      ),
      home: AuthGate(
        authService: authService,
        bookshelfService: bookshelfService,
        notificationService: notificationService,
      ),
    );
  }
}

/// Controla a exibição entre a área de login e a área autenticada do app.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.authService,
    this.bookshelfService = const BookshelfService(),
    this.notificationService = const NotificationService(),
  });

  final AuthService authService;
  final BookshelfService bookshelfService;
  final NotificationService notificationService;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Stream<AuthUser?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = widget.authService.authStateChanges;
  }

  @override
  void didUpdateWidget(covariant AuthGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authService != widget.authService) {
      _authStream = widget.authService.authStateChanges;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthUser?>(
      stream: _authStream,
      initialData: widget.authService.currentUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Verificando sessão...'),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: ErrorView(
                  title: 'Falha ao verificar autenticação',
                  message:
                      'Não foi possível consultar o estado da sua conta no momento.',
                ),
              ),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return LoginScreen(
            key: const ValueKey('logged-out'),
            authService: widget.authService,
          );
        }

        return MainNavigationScreen(
          key: ValueKey(user.uid),
          currentUser: user,
          authService: widget.authService,
          bookshelfService: widget.bookshelfService,
          notificationService: widget.notificationService,
        );
      },
    );
  }
}

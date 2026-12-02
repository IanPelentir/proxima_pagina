import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxima_pagina/app.dart';
import 'package:proxima_pagina/models/bookshelf_entry.dart';
import 'package:proxima_pagina/screens/auth/auth_validators.dart';
import 'package:proxima_pagina/services/auth_service.dart';
import 'package:proxima_pagina/services/bookshelf_service.dart';
import 'package:proxima_pagina/services/notification_service.dart';

class _NoopMessagingClient implements MessagingClient {
  @override
  Future<NotificationMessageData?> getInitialNotification() async => null;

  @override
  Future<NotificationPermissionState> getPermissionStatus() async =>
      NotificationPermissionState.authorized;

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<NotificationMessageData> get onForegroundMessage =>
      const Stream.empty();

  @override
  Stream<NotificationMessageData> get onNotificationOpenedApp =>
      const Stream.empty();

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Future<NotificationPermissionState> requestPermission() async =>
      NotificationPermissionState.authorized;
}

class _EmptyBookshelfStore implements BookshelfStore {
  @override
  Stream<List<BookshelfEntry>> watchEntries(String userId) {
    return Stream.value(const []);
  }

  @override
  Future<String> createEntry({
    required String userId,
    required Map<String, Object?> data,
  }) async => '';

  @override
  Future<void> updateEntry({
    required String userId,
    required String entryId,
    required Map<String, Object?> data,
  }) async {}

  @override
  Future<void> deleteEntry({
    required String userId,
    required String entryId,
  }) async {}
}

class _FakeAuthService implements AuthService {
  _FakeAuthService({AuthUser? initialUser}) : _currentUser = initialUser;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;
  AuthException? nextError;

  @override
  Stream<AuthUser?> get authStateChanges async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    final user = AuthUser(uid: 'uid-login', email: email.trim());
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    final user = AuthUser(uid: 'uid-register', email: email.trim());
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    _currentUser = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  group('AuthValidators e mapeamento de erros', () {
    test('valida e-mail e senha corretamente', () {
      expect(AuthValidators.validateEmail(''), 'Informe seu e-mail.');
      expect(
        AuthValidators.validateEmail('invalido'),
        'Informe um e-mail válido.',
      );
      expect(AuthValidators.validateEmail('leitor@ifro.edu.br'), isNull);

      expect(AuthValidators.validatePassword(''), 'Informe sua senha.');
      expect(
        AuthValidators.validatePassword('12345'),
        'A senha deve ter pelo menos 6 caracteres.',
      );
      expect(AuthValidators.validatePassword('123456'), isNull);
    });

    test('traduz códigos de erro do Firebase Auth para português', () {
      expect(
        AuthService.mapErrorCode('wrong-password'),
        'E-mail ou senha incorretos.',
      );
      expect(
        AuthService.mapErrorCode('email-already-in-use'),
        'Já existe uma conta cadastrada com este e-mail.',
      );
      expect(
        AuthService.mapErrorCode('network-request-failed'),
        'Sem conexão com a internet. Verifique sua rede e tente novamente.',
      );
    });
  });

  group('Fluxo de autenticação e proteção de navegação', () {
    testWidgets('bloqueia área autenticada quando usuário está desconectado', (
      WidgetTester tester,
    ) async {
      final authService = _FakeAuthService();
      final bookshelfService = BookshelfService.withStore(
        _EmptyBookshelfStore(),
      );
      final notificationService = NotificationService.withClient(
        _NoopMessagingClient(),
      );
      addTearDown(authService.dispose);

      await tester.pumpWidget(
        ProximaPaginaApp(
          authService: authService,
          bookshelfService: bookshelfService,
          notificationService: notificationService,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
      expect(find.text('Minha estante'), findsNothing);

      // Validação de campos vazios no login.
      await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
      await tester.pump();
      expect(find.text('Informe seu e-mail.'), findsOneWidget);
      expect(find.text('Informe sua senha.'), findsOneWidget);
    });

    testWidgets('exibe mensagem de erro e permite login com sucesso', (
      WidgetTester tester,
    ) async {
      final authService = _FakeAuthService()
        ..nextError = const AuthException('E-mail ou senha incorretos.');
      final bookshelfService = BookshelfService.withStore(
        _EmptyBookshelfStore(),
      );
      final notificationService = NotificationService.withClient(
        _NoopMessagingClient(),
      );
      addTearDown(authService.dispose);

      await tester.pumpWidget(
        ProximaPaginaApp(
          authService: authService,
          bookshelfService: bookshelfService,
          notificationService: notificationService,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'E-mail'),
        'leitor@ifro.edu.br',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha'),
        '123456',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
      await tester.pumpAndSettle();

      expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
      expect(find.text('Minha estante'), findsNothing);

      // Corrige e entra com sucesso.
      authService.nextError = null;
      await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
      await tester.pumpAndSettle();

      expect(find.text('Encontre a próxima leitura do clube'), findsOneWidget);
      expect(find.text('Minha estante'), findsOneWidget);
    });

    testWidgets('permite cadastro e logout retornando para o login', (
      WidgetTester tester,
    ) async {
      final authService = _FakeAuthService();
      final bookshelfService = BookshelfService.withStore(
        _EmptyBookshelfStore(),
      );
      final notificationService = NotificationService.withClient(
        _NoopMessagingClient(),
      );
      addTearDown(authService.dispose);

      await tester.pumpWidget(
        ProximaPaginaApp(
          authService: authService,
          bookshelfService: bookshelfService,
          notificationService: notificationService,
        ),
      );
      await tester.pumpAndSettle();

      // Abre tela de cadastro.
      await tester.tap(find.text('Não tem conta? Cadastre-se'));
      await tester.pumpAndSettle();
      expect(find.text('Criar conta'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'E-mail'),
        'novo@ifro.edu.br',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha'),
        '123456',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirmar senha'),
        '654321',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Cadastrar'));
      await tester.pump();
      expect(find.text('As senhas não coincidem.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirmar senha'),
        '123456',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Cadastrar'));
      await tester.pumpAndSettle();

      // Usuário autenticado chega à área principal e vê seu e-mail no Perfil.
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      expect(find.text('novo@ifro.edu.br'), findsOneWidget);

      // Realiza logout com confirmação.
      final signOutButton = find.widgetWithText(OutlinedButton, 'Sair');
      await tester.ensureVisible(signOutButton);
      await tester.tap(signOutButton);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
      expect(find.text('novo@ifro.edu.br'), findsNothing);
    });
  });
}

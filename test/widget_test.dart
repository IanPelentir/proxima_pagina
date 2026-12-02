import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxima_pagina/app.dart';
import 'package:proxima_pagina/models/bookshelf_entry.dart';
import 'package:proxima_pagina/screens/home/search_screen.dart';
import 'package:proxima_pagina/services/auth_service.dart';
import 'package:proxima_pagina/services/bookshelf_service.dart';
import 'package:proxima_pagina/services/notification_service.dart';
import 'package:proxima_pagina/services/open_library_service.dart';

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

class _AuthenticatedFakeAuthService implements AuthService {
  final _controller = StreamController<AuthUser?>.broadcast();
  final _user = const AuthUser(uid: 'test-uid', email: 'leitor@ifro.edu.br');

  @override
  Stream<AuthUser?> get authStateChanges async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _user;

  @override
  Future<AuthUser> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async => _user;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async => _user;

  @override
  Future<void> signOut() async {}

  Future<void> dispose() => _controller.close();
}

void main() {
  testWidgets('Navegação principal entre abas funciona corretamente', (
    WidgetTester tester,
  ) async {
    final authService = _AuthenticatedFakeAuthService();
    final bookshelfService = BookshelfService.withStore(_EmptyBookshelfStore());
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

    expect(find.text('Próxima Página'), findsOneWidget);
    expect(find.text('Encontre a próxima leitura do clube'), findsOneWidget);

    await tester.tap(find.text('Minha estante'));
    await tester.pumpAndSettle();
    expect(find.text('Sua estante está vazia'), findsOneWidget);
    expect(find.text('Para ler'), findsOneWidget);
    expect(find.text('Lido'), findsOneWidget);

    final goToSearchButton = find.text('Ir para Pesquisa');
    await tester.ensureVisible(goToSearchButton);
    await tester.tap(goToSearchButton);
    await tester.pumpAndSettle();
    expect(find.text('Encontre a próxima leitura do clube'), findsOneWidget);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('leitor@ifro.edu.br'), findsOneWidget);
  });

  testWidgets(
    'SearchScreen valida campo vazio, exibe resultados e abre detalhes',
    (WidgetTester tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/search.json') {
          return http.Response(
            jsonEncode({
              'docs': [
                {
                  'key': '/works/OL1003040W',
                  'title': 'Dom Casmurro',
                  'author_name': ['Machado de Assis'],
                  'first_publish_year': 1899,
                  'edition_count': 113,
                },
                {'key': '/works/OL999999W', 'title': 'Obra Sem Autor'},
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/works/OL1003040W.json') {
          return http.Response(
            jsonEncode({
              'description': 'Romance clássico da literatura brasileira.',
              'subjects': ['Literatura brasileira', 'Romance'],
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      final service = OpenLibraryService(client: mockClient);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SearchScreen(openLibraryService: service)),
        ),
      );

      // Validação de campo vazio.
      await tester.tap(find.widgetWithText(FilledButton, 'Pesquisar'));
      await tester.pump();
      expect(
        find.text('Informe um título ou autor para pesquisar.'),
        findsOneWidget,
      );

      // Pesquisa por título.
      await tester.tap(find.text('Título'));
      await tester.enterText(find.byType(TextFormField), 'Dom Casmurro');
      await tester.tap(find.widgetWithText(FilledButton, 'Pesquisar'));
      await tester.pumpAndSettle();

      expect(find.text('Dom Casmurro'), findsNWidgets(2));
      expect(find.text('Machado de Assis'), findsOneWidget);
      expect(find.text('Autor não informado'), findsOneWidget);

      // Abre detalhes do livro selecionado.
      await tester.tap(find.text('Machado de Assis'));
      await tester.pumpAndSettle();

      expect(find.text('Detalhes'), findsOneWidget);
      expect(find.text('Publicado em 1899'), findsOneWidget);
      expect(
        find.text('Romance clássico da literatura brasileira.'),
        findsOneWidget,
      );
      expect(find.text('Literatura brasileira'), findsOneWidget);
    },
  );

  testWidgets('SearchScreen exibe estados de lista vazia e erro de conexão', (
    WidgetTester tester,
  ) async {
    var shouldFail = true;
    final mockClient = MockClient((request) async {
      if (shouldFail) {
        throw const SocketException('Sem internet');
      }
      return http.Response(jsonEncode({'docs': []}), 200);
    });

    final service = OpenLibraryService(client: mockClient);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SearchScreen(openLibraryService: service)),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'Inexistente');
    await tester.tap(find.widgetWithText(FilledButton, 'Pesquisar'));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível concluir a busca'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);

    // Tenta novamente e recebe lista vazia.
    shouldFail = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum livro encontrado'), findsOneWidget);
  });
}

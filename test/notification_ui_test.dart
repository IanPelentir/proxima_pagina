import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxima_pagina/models/bookshelf_entry.dart';
import 'package:proxima_pagina/screens/home/main_navigation_screen.dart';
import 'package:proxima_pagina/screens/profile/profile_screen.dart';
import 'package:proxima_pagina/services/auth_service.dart';
import 'package:proxima_pagina/services/bookshelf_service.dart';
import 'package:proxima_pagina/services/notification_service.dart';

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

class _TestMessagingClient implements MessagingClient {
  final _foregroundController =
      StreamController<NotificationMessageData>.broadcast();
  final _openedAppController =
      StreamController<NotificationMessageData>.broadcast();
  final _tokenRefreshController = StreamController<String>.broadcast();

  NotificationPermissionState permissionStatus =
      NotificationPermissionState.notDetermined;
  NotificationPermissionState requestResult =
      NotificationPermissionState.authorized;
  int requestCalls = 0;
  String? token = 'abcdef1234567890wxyz';
  NotificationMessageData? initialNotification;

  @override
  Future<NotificationPermissionState> getPermissionStatus() async =>
      permissionStatus;

  @override
  Future<NotificationPermissionState> requestPermission() async {
    requestCalls++;
    permissionStatus = requestResult;
    return permissionStatus;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => _tokenRefreshController.stream;

  @override
  Stream<NotificationMessageData> get onForegroundMessage =>
      _foregroundController.stream;

  @override
  Stream<NotificationMessageData> get onNotificationOpenedApp =>
      _openedAppController.stream;

  @override
  Future<NotificationMessageData?> getInitialNotification() async =>
      initialNotification;

  void emitForeground(NotificationMessageData message) {
    _foregroundController.add(message);
  }

  void emitOpenedApp(NotificationMessageData message) {
    _openedAppController.add(message);
  }

  Future<void> dispose() async {
    await _foregroundController.close();
    await _openedAppController.close();
    await _tokenRefreshController.close();
  }
}

void main() {
  group('Integração FCM na interface', () {
    testWidgets(
      'MainNavigationScreen solicita permissão, exibe mensagem em primeiro plano e trata abertura por toque',
      (WidgetTester tester) async {
        final messagingClient = _TestMessagingClient()
          ..initialNotification = const NotificationMessageData(
            title: 'Próxima Página',
            body: 'Escolha um livro para o próximo encontro.',
          );
        addTearDown(messagingClient.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: MainNavigationScreen(
              currentUser: const AuthUser(
                uid: 'uid-1',
                email: 'leitor@ifro.edu.br',
              ),
              bookshelfService: BookshelfService.withStore(
                _EmptyBookshelfStore(),
              ),
              notificationService: NotificationService.withClient(
                messagingClient,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(messagingClient.requestCalls, 1);
        expect(
          find.text(
            'Notificação aberta: Próxima Página: Escolha um livro para o próximo encontro.',
          ),
          findsOneWidget,
        );

        // Muda para a aba Perfil e simula toque em notificação em segundo plano.
        await tester.tap(find.text('Perfil'));
        await tester.pumpAndSettle();
        expect(find.text('Notificações do clube (FCM)'), findsOneWidget);

        messagingClient.emitOpenedApp(
          const NotificationMessageData(
            body: 'Próxima Página: escolha um livro para o próximo encontro.',
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Notificação aberta: Próxima Página: escolha um livro para o próximo encontro.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Encontre a próxima leitura do clube'),
          findsOneWidget,
        );

        // Simula mensagem recebida com o aplicativo aberto.
        messagingClient.emitForeground(
          const NotificationMessageData(
            title: 'Clube',
            body: 'Nova indicação disponível.',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Clube: Nova indicação disponível.'), findsOneWidget);
      },
    );

    testWidgets(
      'ProfileScreen exibe status de permissão, oculta token por padrão e copia com segurança',
      (WidgetTester tester) async {
        final messagingClient = _TestMessagingClient()
          ..permissionStatus = NotificationPermissionState.denied
          ..requestResult = NotificationPermissionState.authorized;
        addTearDown(messagingClient.dispose);

        String? copiedClipboardText;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (MethodCall methodCall) async {
            if (methodCall.method == 'Clipboard.setData') {
              final args = methodCall.arguments as Map<Object?, Object?>;
              copiedClipboardText = args['text'] as String?;
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ProfileScreen(
                currentUser: const AuthUser(
                  uid: 'uid-1',
                  email: 'leitor@ifro.edu.br',
                ),
                notificationService: NotificationService.withClient(
                  messagingClient,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Status: Negadas'), findsOneWidget);
        expect(find.text('Permitir notificações'), findsOneWidget);
        expect(find.text('abcdef1234567890wxyz'), findsNothing);
        expect(find.text('abcdef••••••wxyz'), findsNothing);

        // Solicita permissão.
        await tester.tap(find.text('Permitir notificações'));
        await tester.pumpAndSettle();
        expect(find.text('Status: Autorizadas'), findsOneWidget);

        // Expõe painel de teste mantendo o token mascarado na tela.
        final toggleButton = find.text('Mostrar opções de teste (FCM)');
        await tester.ensureVisible(toggleButton);
        await tester.tap(toggleButton);
        await tester.pumpAndSettle();

        expect(find.text('abcdef••••••wxyz'), findsOneWidget);
        expect(find.text('abcdef1234567890wxyz'), findsNothing);

        final copyButton = find.text('Copiar token');
        await tester.ensureVisible(copyButton);
        await tester.tap(copyButton);
        await tester.pumpAndSettle();

        expect(copiedClipboardText, 'abcdef1234567890wxyz');
        expect(
          find.text('Token de teste copiado com segurança.'),
          findsOneWidget,
        );
      },
    );
  });
}

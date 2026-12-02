import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxima_pagina/services/notification_service.dart';

class _FakeMessagingClient implements MessagingClient {
  final _tokenRefreshController = StreamController<String>.broadcast();
  final _foregroundController =
      StreamController<NotificationMessageData>.broadcast();
  final _openedAppController =
      StreamController<NotificationMessageData>.broadcast();

  NotificationPermissionState permissionStatus =
      NotificationPermissionState.notDetermined;
  NotificationPermissionState requestResult =
      NotificationPermissionState.authorized;
  String? token = 'fake-fcm-token-1234567890';
  NotificationMessageData? initialNotification;
  FirebaseException? nextError;

  @override
  Future<NotificationPermissionState> getPermissionStatus() async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    return permissionStatus;
  }

  @override
  Future<NotificationPermissionState> requestPermission() async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    permissionStatus = requestResult;
    return permissionStatus;
  }

  @override
  Future<String?> getToken() async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    return token;
  }

  @override
  Stream<String> get onTokenRefresh => _tokenRefreshController.stream;

  @override
  Stream<NotificationMessageData> get onForegroundMessage =>
      _foregroundController.stream;

  @override
  Stream<NotificationMessageData> get onNotificationOpenedApp =>
      _openedAppController.stream;

  @override
  Future<NotificationMessageData?> getInitialNotification() async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    return initialNotification;
  }

  void emitForeground(NotificationMessageData message) {
    _foregroundController.add(message);
  }

  void emitOpenedApp(NotificationMessageData message) {
    _openedAppController.add(message);
  }

  void emitTokenRefresh(String newToken) {
    _tokenRefreshController.add(newToken);
  }

  Future<void> dispose() async {
    await _tokenRefreshController.close();
    await _foregroundController.close();
    await _openedAppController.close();
  }
}

void main() {
  group('NotificationPermissionState e NotificationMessageData', () {
    test('mapeia AuthorizationStatus e isGranted corretamente', () {
      expect(
        NotificationPermissionState.fromAuthorizationStatus(
          AuthorizationStatus.authorized,
        ),
        NotificationPermissionState.authorized,
      );
      expect(NotificationPermissionState.authorized.isGranted, isTrue);
      expect(NotificationPermissionState.provisional.isGranted, isTrue);
      expect(NotificationPermissionState.denied.isGranted, isFalse);
      expect(
        NotificationPermissionState.fromAuthorizationStatus(
          AuthorizationStatus.deniedPermanently,
        ),
        NotificationPermissionState.deniedPermanently,
      );
      expect(NotificationPermissionState.deniedPermanently.isGranted, isFalse);
      expect(NotificationPermissionState.notDetermined.isGranted, isFalse);
    });

    test('formata displayText e mascara token com segurança', () {
      const both = NotificationMessageData(
        title: 'Próxima Página',
        body: 'Escolha um livro para o próximo encontro.',
      );
      expect(
        both.displayText,
        'Próxima Página: Escolha um livro para o próximo encontro.',
      );

      const onlyBody = NotificationMessageData(
        body: 'Próxima Página: escolha um livro para o próximo encontro.',
      );
      expect(
        onlyBody.displayText,
        'Próxima Página: escolha um livro para o próximo encontro.',
      );

      const empty = NotificationMessageData();
      expect(
        empty.displayText,
        'Você recebeu uma notificação do Próxima Página.',
      );

      expect(
        NotificationService.maskToken('abcdef1234567890wxyz'),
        'abcdef••••••wxyz',
      );
      expect(NotificationService.maskToken('curto'), '••••••••');
    });
  });

  group('NotificationService', () {
    late _FakeMessagingClient client;
    late NotificationService service;

    setUp(() {
      client = _FakeMessagingClient();
      service = NotificationService.withClient(client);
    });

    tearDown(() async {
      await client.dispose();
    });

    test('solicita permissão e obtém token sem falhas', () async {
      expect(
        await service.getPermissionStatus(),
        NotificationPermissionState.notDetermined,
      );

      final updated = await service.requestPermission();
      expect(updated, NotificationPermissionState.authorized);
      expect(await service.getToken(), 'fake-fcm-token-1234567890');
    });

    test(
      'emite mensagens em primeiro plano, abertura e token refresh',
      () async {
        client.initialNotification = const NotificationMessageData(
          messageId: 'm-0',
          title: 'Próxima Página',
          body: 'Aberto pelo toque inicial.',
        );

        final initial = await service.getInitialNotification();
        expect(initial?.messageId, 'm-0');

        final foregroundEvents = <NotificationMessageData>[];
        final openedEvents = <NotificationMessageData>[];
        final refreshedTokens = <String>[];

        final sub1 = service.onForegroundMessage.listen(foregroundEvents.add);
        final sub2 = service.onNotificationOpenedApp.listen(openedEvents.add);
        final sub3 = service.onTokenRefresh.listen(refreshedTokens.add);

        client.emitForeground(
          const NotificationMessageData(
            messageId: 'm-1',
            body: 'Em primeiro plano',
          ),
        );
        client.emitOpenedApp(
          const NotificationMessageData(
            messageId: 'm-2',
            body: 'Toque em segundo plano',
          ),
        );
        client.emitTokenRefresh('novo-token-123456');

        await pumpEventQueue();
        await sub1.cancel();
        await sub2.cancel();
        await sub3.cancel();

        expect(foregroundEvents.single.messageId, 'm-1');
        expect(openedEvents.single.messageId, 'm-2');
        expect(refreshedTokens.single, 'novo-token-123456');
      },
    );

    test(
      'converte erros do Firebase em NotificationException amigável',
      () async {
        client.nextError = FirebaseException(
          plugin: 'firebase_messaging',
          code: 'unknown',
        );

        await expectLater(
          () => service.requestPermission(),
          throwsA(isA<NotificationException>()),
        );
        await expectLater(
          () => service.getToken(),
          throwsA(isA<NotificationException>()),
        );
      },
    );
  });
}

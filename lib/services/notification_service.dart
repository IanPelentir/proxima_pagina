import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Estado simplificado da autorização de notificações no dispositivo.
enum NotificationPermissionState {
  authorized('Autorizadas'),
  provisional('Provisórias'),
  denied('Negadas'),
  deniedPermanently('Bloqueadas nas configurações'),
  notDetermined('Não solicitadas');

  const NotificationPermissionState(this.label);

  final String label;

  /// Indica se o usuário autorizou o recebimento de notificações.
  bool get isGranted =>
      this == NotificationPermissionState.authorized ||
      this == NotificationPermissionState.provisional;

  /// Converte o status nativo do `firebase_messaging` para [NotificationPermissionState].
  static NotificationPermissionState fromAuthorizationStatus(
    AuthorizationStatus status,
  ) {
    switch (status) {
      case AuthorizationStatus.authorized:
        return NotificationPermissionState.authorized;
      case AuthorizationStatus.provisional:
        return NotificationPermissionState.provisional;
      case AuthorizationStatus.denied:
        return NotificationPermissionState.denied;
      case AuthorizationStatus.deniedPermanently:
        return NotificationPermissionState.deniedPermanently;
      case AuthorizationStatus.notDetermined:
        return NotificationPermissionState.notDetermined;
    }
  }
}

/// Representação imutável de uma notificação recebida via FCM.
class NotificationMessageData {
  const NotificationMessageData({
    this.messageId,
    this.title,
    this.body,
    this.data = const {},
  });

  final String? messageId;
  final String? title;
  final String? body;
  final Map<String, Object?> data;

  /// Converte um [RemoteMessage] do Firebase Cloud Messaging.
  factory NotificationMessageData.fromRemoteMessage(RemoteMessage message) {
    return NotificationMessageData(
      messageId: message.messageId,
      title: message.notification?.title,
      body: message.notification?.body,
      data: Map<String, Object?>.unmodifiable(message.data),
    );
  }

  /// Retorna o texto formatado da notificação para exibição ao usuário.
  String get displayText {
    final titleText = title?.trim() ?? '';
    final bodyText = body?.trim() ?? '';
    if (titleText.isNotEmpty && bodyText.isNotEmpty) {
      return '$titleText: $bodyText';
    }
    if (bodyText.isNotEmpty) {
      return bodyText;
    }
    if (titleText.isNotEmpty) {
      return titleText;
    }
    return 'Você recebeu uma notificação do Próxima Página.';
  }
}

/// Exceção com mensagem amigável para falhas relacionadas a notificações FCM.
class NotificationException implements Exception {
  const NotificationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Abstração de acesso ao cliente FCM para permitir testes unitários isolados.
abstract interface class MessagingClient {
  Future<NotificationPermissionState> getPermissionStatus();

  Future<NotificationPermissionState> requestPermission();

  Future<String?> getToken();

  Stream<String> get onTokenRefresh;

  Stream<NotificationMessageData> get onForegroundMessage;

  Stream<NotificationMessageData> get onNotificationOpenedApp;

  Future<NotificationMessageData?> getInitialNotification();
}

class _FirebaseMessagingClient implements MessagingClient {
  const _FirebaseMessagingClient([this._instance]);

  final FirebaseMessaging? _instance;

  FirebaseMessaging get _messaging => _instance ?? FirebaseMessaging.instance;

  @override
  Future<NotificationPermissionState> getPermissionStatus() async {
    final settings = await _messaging.getNotificationSettings();
    return NotificationPermissionState.fromAuthorizationStatus(
      settings.authorizationStatus,
    );
  }

  @override
  Future<NotificationPermissionState> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return NotificationPermissionState.fromAuthorizationStatus(
      settings.authorizationStatus,
    );
  }

  // O envio de mensagem de teste no Console do Firebase usa o token de registro FCM.
  @override
  // ignore: deprecated_member_use
  Future<String?> getToken() => _messaging.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<NotificationMessageData> get onForegroundMessage {
    return FirebaseMessaging.onMessage.map(
      NotificationMessageData.fromRemoteMessage,
    );
  }

  @override
  Stream<NotificationMessageData> get onNotificationOpenedApp {
    return FirebaseMessaging.onMessageOpenedApp.map(
      NotificationMessageData.fromRemoteMessage,
    );
  }

  @override
  Future<NotificationMessageData?> getInitialNotification() async {
    final initial = await _messaging.getInitialMessage();
    if (initial == null) {
      return null;
    }
    return NotificationMessageData.fromRemoteMessage(initial);
  }
}

/// Serviço responsável por gerenciar permissões, token e eventos do FCM.
class NotificationService {
  const NotificationService([FirebaseMessaging? messaging])
    : _client = const _FirebaseMessagingClient(),
      _messaging = messaging;

  const NotificationService.withClient(MessagingClient client)
    : _client = client,
      _messaging = null;

  final MessagingClient _client;
  final FirebaseMessaging? _messaging;

  MessagingClient get _effectiveClient {
    final messaging = _messaging;
    if (messaging != null) {
      return _FirebaseMessagingClient(messaging);
    }
    return _client;
  }

  /// Consulta o estado atual da permissão de notificações sem abrir diálogo.
  Future<NotificationPermissionState> getPermissionStatus() async {
    try {
      return await _effectiveClient.getPermissionStatus();
    } on FirebaseException {
      throw const NotificationException(
        'Não foi possível verificar a permissão de notificações.',
      );
    } catch (_) {
      throw const NotificationException(
        'Não foi possível verificar a permissão de notificações.',
      );
    }
  }

  /// Solicita autorização de notificações ao usuário quando necessário.
  Future<NotificationPermissionState> requestPermission() async {
    try {
      return await _effectiveClient.requestPermission();
    } on FirebaseException {
      throw const NotificationException(
        'Não foi possível solicitar a permissão de notificações.',
      );
    } catch (_) {
      throw const NotificationException(
        'Não foi possível solicitar a permissão de notificações.',
      );
    }
  }

  /// Obtém o token FCM do dispositivo sem registrá-lo em logs.
  Future<String?> getToken() async {
    try {
      final token = await _effectiveClient.getToken();
      if (token == null) {
        return null;
      }
      final trimmed = token.trim();
      return trimmed.isEmpty ? null : trimmed;
    } on FirebaseException {
      throw const NotificationException(
        'Não foi possível obter o token de notificação deste dispositivo.',
      );
    } catch (_) {
      throw const NotificationException(
        'Não foi possível obter o token de notificação deste dispositivo.',
      );
    }
  }

  /// Emite novos tokens caso o FCM renove a identificação do dispositivo.
  Stream<String> get onTokenRefresh => _effectiveClient.onTokenRefresh;

  /// Emite notificações recebidas enquanto o aplicativo está aberto.
  Stream<NotificationMessageData> get onForegroundMessage =>
      _effectiveClient.onForegroundMessage;

  /// Emite notificações que reabriram o app a partir do segundo plano.
  Stream<NotificationMessageData> get onNotificationOpenedApp =>
      _effectiveClient.onNotificationOpenedApp;

  /// Retorna a notificação que abriu o aplicativo quando ele estava encerrado.
  Future<NotificationMessageData?> getInitialNotification() async {
    try {
      return await _effectiveClient.getInitialNotification();
    } on FirebaseException {
      throw const NotificationException(
        'Não foi possível verificar a notificação inicial.',
      );
    } catch (_) {
      throw const NotificationException(
        'Não foi possível verificar a notificação inicial.',
      );
    }
  }

  /// Oculta o miolo do token para exibição segura na interface.
  static String maskToken(String token) {
    final trimmed = token.trim();
    if (trimmed.length <= 12) {
      return '••••••••';
    }
    final prefix = trimmed.substring(0, 6);
    final suffix = trimmed.substring(trimmed.length - 4);
    return '$prefix••••••$suffix';
  }
}

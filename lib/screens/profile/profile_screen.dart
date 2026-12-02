import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/auth_service.dart';
import '../../services/notification_service.dart';

/// Tela de perfil exibindo conta autenticada, notificações FCM e ação de sair.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.currentUser,
    this.authService = const AuthService(),
    this.notificationService = const NotificationService(),
    this.notificationRevision = 0,
  });

  final AuthUser currentUser;
  final AuthService authService;
  final NotificationService notificationService;
  final int notificationRevision;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isSigningOut = false;
  bool _isLoadingNotification = true;
  bool _isRequestingPermission = false;
  bool _isLoadingToken = false;
  bool _showTokenPanel = false;

  NotificationPermissionState _permissionState =
      NotificationPermissionState.notDetermined;
  String? _fcmToken;
  String? _notificationError;

  StreamSubscription<String>? _tokenRefreshSubscription;

  @override
  void initState() {
    super.initState();
    _tokenRefreshSubscription = widget.notificationService.onTokenRefresh
        .listen((newToken) {
          if (!mounted) {
            return;
          }
          setState(() {
            _fcmToken = newToken;
          });
        });
    _loadNotificationStatus();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notificationRevision != widget.notificationRevision ||
        oldWidget.notificationService != widget.notificationService) {
      _loadNotificationStatus();
    }
  }

  @override
  void dispose() {
    _tokenRefreshSubscription?.cancel();
    super.dispose();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _loadNotificationStatus() async {
    setState(() {
      _isLoadingNotification = true;
      _notificationError = null;
    });

    try {
      final status = await widget.notificationService.getPermissionStatus();
      if (!mounted) {
        return;
      }
      setState(() {
        _permissionState = status;
        _isLoadingNotification = false;
      });
    } on NotificationException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingNotification = false;
        _notificationError = error.message;
      });
    }
  }

  Future<void> _requestPermission() async {
    if (_isRequestingPermission) {
      return;
    }

    setState(() {
      _isRequestingPermission = true;
      _notificationError = null;
    });

    try {
      final status = await widget.notificationService.requestPermission();
      if (!mounted) {
        return;
      }
      setState(() {
        _permissionState = status;
        _isRequestingPermission = false;
      });

      if (status.isGranted) {
        _showSnackBar('Notificações autorizadas neste dispositivo.');
        if (_showTokenPanel) {
          await _loadToken();
        }
      } else {
        _showSnackBar('Permissão de notificações: ${status.label}.');
      }
    } on NotificationException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isRequestingPermission = false;
        _notificationError = error.message;
      });
    }
  }

  Future<void> _toggleTokenPanel() async {
    final nextVisible = !_showTokenPanel;
    setState(() {
      _showTokenPanel = nextVisible;
    });
    if (nextVisible && _fcmToken == null) {
      await _loadToken();
    }
  }

  Future<void> _loadToken() async {
    if (_isLoadingToken) {
      return;
    }

    setState(() {
      _isLoadingToken = true;
      _notificationError = null;
    });

    try {
      final token = await widget.notificationService.getToken();
      if (!mounted) {
        return;
      }
      setState(() {
        _fcmToken = token;
        _isLoadingToken = false;
      });
    } on NotificationException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoadingToken = false;
        _notificationError = error.message;
      });
    }
  }

  Future<void> _copyToken() async {
    final token = _fcmToken;
    if (token == null || token.isEmpty) {
      return;
    }

    await Clipboard.setData(ClipboardData(text: token));
    if (!mounted) {
      return;
    }
    _showSnackBar('Token de teste copiado com segurança.');
  }

  Future<void> _confirmAndSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sair da conta'),
          content: const Text(
            'Deseja encerrar sua sessão atual no Próxima Página?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sair'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isSigningOut = true;
    });

    try {
      await widget.authService.signOut();
    } on AuthException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSigningOut = false;
      });
      _showSnackBar(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final email = widget.currentUser.email;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colorScheme.primaryContainer,
                    child: Icon(
                      Icons.person_outline,
                      size: 28,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Conta conectada',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email != null && email.isNotEmpty
                              ? email
                              : 'E-mail não informado',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildNotificationCard(theme, colorScheme),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sobre o Próxima Página',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Aplicativo de curadoria literária desenvolvido em etapas para a disciplina de Programação Mobile I (IFRO).',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _isSigningOut ? null : _confirmAndSignOut,
            icon: _isSigningOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            label: const Text('Sair'),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(ThemeData theme, ColorScheme colorScheme) {
    final isGranted = _permissionState.isGranted;
    final token = _fcmToken;
    final errorMessage = _notificationError;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isGranted
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color: isGranted ? colorScheme.primary : colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Notificações do clube (FCM)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_isLoadingNotification)
              const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('Verificando permissão de notificações...'),
                ],
              )
            else ...[
              Text(
                'Status: ${_permissionState.label}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (_permissionState ==
                  NotificationPermissionState.deniedPermanently) ...[
                const SizedBox(height: 6),
                Text(
                  'As notificações estão bloqueadas nas configurações do Android. Habilite-as nos ajustes do aplicativo para receber avisos.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (!isGranted) ...[
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: _isRequestingPermission
                      ? null
                      : _requestPermission,
                  icon: _isRequestingPermission
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.notifications_outlined),
                  label: const Text('Permitir notificações'),
                ),
              ],
            ],
            if (errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                errorMessage,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _toggleTokenPanel,
              icon: const Icon(Icons.vpn_key_outlined, size: 18),
              label: Text(
                _showTokenPanel
                    ? 'Ocultar opções de teste (FCM)'
                    : 'Mostrar opções de teste (FCM)',
              ),
            ),
            if (_showTokenPanel) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Token do dispositivo (uso restrito para teste no Console Firebase)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (_isLoadingToken)
                      const Text('Obtendo token do dispositivo...')
                    else if (token != null)
                      Text(
                        NotificationService.maskToken(token),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      )
                    else
                      Text(
                        'Token indisponível no momento.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      'Segurança: não mostre ou publique o token completo em vídeos ou repositórios.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (token != null)
                          OutlinedButton.icon(
                            onPressed: _copyToken,
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('Copiar token'),
                          ),
                        TextButton.icon(
                          onPressed: _isLoadingToken ? null : _loadToken,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Atualizar token'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

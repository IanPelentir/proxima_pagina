import 'package:flutter/material.dart';

/// Etiqueta visual para diferenciar os status da estante com ícone e texto.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  /// Status padrão para livros que ainda serão lidos pelo clube.
  const StatusBadge.toRead({super.key})
    : label = 'Para ler',
      icon = Icons.schedule,
      backgroundColor = const Color(0xFFFFF3CD),
      foregroundColor = const Color(0xFF664D03);

  /// Status padrão para livros já concluídos.
  const StatusBadge.read({super.key})
    : label = 'Lido',
      icon = Icons.check_circle_outline,
      backgroundColor = const Color(0xFFD1E7DD),
      foregroundColor = const Color(0xFF0F5132);

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foregroundColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

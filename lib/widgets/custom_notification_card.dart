// ignore_for_file: unreachable_switch_default

import 'package:flutter/material.dart';

enum NotificationType { success, error, info }

class CustomNotificationCard extends StatelessWidget {
  final String message;
  final NotificationType type;

  const CustomNotificationCard({
    super.key,
    required this.message,
    required this.type,
  });

  // Helper para obtener el color y el ícono según el tipo
  Map<String, dynamic> _getTheme(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return {'color': Colors.green.shade700, 'icon': Icons.check_circle};
      case NotificationType.error:
        return {'color': Colors.red.shade700, 'icon': Icons.error};
      case NotificationType.info:
      default:
        return {'color': Colors.blue.shade700, 'icon': Icons.info};
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = _getTheme(type);
    final Color color = theme['color'];
    final IconData icon = theme['icon'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            // ignore: deprecated_member_use
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

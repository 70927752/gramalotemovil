import 'package:flutter/material.dart';
import 'package:gramalote_movil/widgets/custom_notification_card.dart';

class NotificationService {
  // Ocultar constructor para que no se pueda instanciar
  NotificationService._();

  static void show(
    BuildContext context, {
    required String message,
    required NotificationType type,
  }) {
    // Ocultar cualquier SnackBar anterior para evitar apilamiento
    //ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        // Usamos nuestro widget personalizado como contenido
        content: CustomNotificationCard(message: message, type: type),
        // Hacemos que la SnackBar sea flotante y con fondo transparente
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        // Margen para que no toque los bordes
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // Métodos de ayuda para no tener que escribir el tipo cada vez
  static void showSuccess(BuildContext context, {required String message}) {
    show(context, message: message, type: NotificationType.success);
  }

  static void showError(BuildContext context, {required String message}) {
    show(context, message: message, type: NotificationType.error);
  }

  static void showInfo(BuildContext context, {required String message}) {
    show(context, message: message, type: NotificationType.info);
  }
}

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:logistica_transporte/firebase_options.dart';
import 'package:logistica_transporte/widgets/custom_notification_card.dart';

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
    _showCustomSnackBar(
      context,
      message,
      color: Colors.green.shade700,
      icon: Icons.check_circle_rounded,
    );
  }

  static void showError(BuildContext context, {required String message}) {
    // Limpiamos el mensaje de excepciones técnicas feas si las hay
    final cleanMessage = message.replaceAll("Exception: ", "");

    _showCustomSnackBar(
      context,
      cleanMessage,
      color: Colors.red.shade700,
      icon: Icons.error_outline_rounded,
    );
  }

  static void _showCustomSnackBar(
    BuildContext context,
    String message, {
    required Color color,
    required IconData icon,
  }) {
    ScaffoldMessenger.of(
      context,
    ).hideCurrentSnackBar(); // Ocultar anterior si hay

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating, // Flotante se ve más moderno
        elevation: 6,
        margin: const EdgeInsets.all(20), // Margen alrededor
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        duration: const Duration(milliseconds: 4000),
      ),
    );
  }

  static void showInfo(BuildContext context, {required String message}) {
    show(context, message: message, type: NotificationType.info);
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kDebugMode) {
    print("--- Manejador de Background ---");
    print("Mensaje recibido: ${message.messageId}");
    print("Data: ${message.data}");
  }
  await _playNotificationSound(message.data);
}

// Lógica centralizada para reproducir el sonido
Future<void> _playNotificationSound(Map<String, dynamic> data) async {
  final String? posicion = data['posicion'];
  if (posicion == null) return;

  String? audioFile;
  switch (posicion) {
    case '1':
      audioFile = 'audio/primero.mp3';
      break;
    case '2':
      audioFile = 'audio/segundo.mp3';
      break;
    case '3':
      audioFile = 'audio/tercero.mp3';
      break;
  }

  if (audioFile != null) {
    try {
      final audioPlayer = AudioPlayer();
      await audioPlayer.setReleaseMode(ReleaseMode.stop);
      await audioPlayer.play(AssetSource(audioFile));
      if (kDebugMode) {
        print("Reproduciendo: $audioFile");
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error al reproducir audio: $e");
      }
    }
  }
}

// --- NUEVA CLASE (RENOMBRADA) PARA EVITAR CONFLICTOS ---
class FirebaseMessagingService {
  // Hacemos el servicio un Singleton
  FirebaseMessagingService._privateConstructor();
  static final FirebaseMessagingService instance =
      FirebaseMessagingService._privateConstructor();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  Future<void> init() async {
    await _requestPermissions();

    // Listener para app ABIERTA (Foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (kDebugMode) {
        print("--- Mensaje en Foreground ---");
        print("Data: ${message.data}");
      }
      _playNotificationSound(message.data);
    });

    // Listener para TAP en la notificación
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      if (kDebugMode) {
        print("--- Notificación Abierta ---");
        print("Data: ${message.data}");
      }
      // Aquí puedes navegar a una pantalla específica
    });
  }

  Future<void> _requestPermissions() async {
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (kDebugMode) {
      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('Permisos de notificación concedidos.');
      } else {
        print('Permisos de notificación denegados.');
      }
    }
  }

  Future<String?> getFCMToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      if (kDebugMode) {
        print("--- MI TOKEN FCM ---");
        print(token);
        print("--------------------");
      }
      return token;
    } catch (e) {
      if (kDebugMode) {
        print("Error al obtener token FCM: $e");
      }
      return null;
    }
  }
}

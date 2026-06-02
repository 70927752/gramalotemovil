import 'package:flutter/material.dart';
import 'package:logistica_transporte/screens/screens.dart';
import 'package:logistica_transporte/services/session_service.dart';
import 'package:logistica_transporte/widgets/loading_indicator.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:provider/provider.dart';
import 'package:logistica_transporte/providers/websocket_provider.dart';

import 'package:logistica_transporte/services/notification_service.dart'; // Para FirebaseMessagingService
import 'package:logistica_transporte/api/api_service.dart'; // Para ApiService
import 'dart:io';

class AuthCheckScreen extends StatefulWidget {
  const AuthCheckScreen({super.key});

  @override
  State<AuthCheckScreen> createState() => _AuthCheckScreenState();
}

class _AuthCheckScreenState extends State<AuthCheckScreen> {
  final ApiService _apiService = ApiService();
  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    // Esperamos un poco para que la UI se construya
    await Future.delayed(const Duration(milliseconds: 500));

    final token = await SessionService.getToken();

    if (token != null && !JwtDecoder.isExpired(token)) {
      _enviarTokenFCM(token);
      if (mounted) {
        Provider.of<WebSocketProvider>(context, listen: false).connect(token);
      }

      final decodedToken = JwtDecoder.decode(token);
      final String userRole = decodedToken['rol'] ?? 'USUARIO';

      Widget homeScreen = (userRole == 'CONDUCTOR')
          ? DriverHomeScreen(token: token)
          : PassengerHomeScreen(token: token);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => homeScreen),
      );
    } else {
      // Si no hay token o ha expirado, vamos al login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  Future<void> _enviarTokenFCM(String jwtToken) async {
    // Esta lógica solo debe ejecutarse en un dispositivo real
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        // 1. Obtener el token FCM del dispositivo
        String? fcmToken = await FirebaseMessagingService.instance
            .getFCMToken();

        if (fcmToken != null) {
          // 2. Enviar este token al backend
          await _apiService.sendFCMToken(jwtToken, fcmToken);
        }
      } catch (e) {
        print("Error al enviar el token FCM durante el AuthCheck: $e");
        // No bloqueamos al usuario, solo logueamos el error.
      }
    } else {
      print(
        "Plataforma no soportada para FCM (probablemente web/desktop). Omitiendo envío de token.",
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Muestra un indicador de carga mientras se verifica el token
    return const Scaffold(body: Center(child: LoadingIndicator()));
  }
}

import 'package:flutter/material.dart';
import 'package:logistica_transporte/screens/screens.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/services/services.dart';
import 'package:logistica_transporte/widgets/widgets.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';
import '../api/api_service.dart';

import 'package:provider/provider.dart';
import 'package:logistica_transporte/providers/websocket_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userController = TextEditingController();
  final _passwordController = TextEditingController();
  final ApiService _apiService = ApiService();

  @override
  void dispose() {
    _userController.dispose();
    _passwordController.dispose();
    _checkForUpdate();
    super.dispose();
  }

  Future<void> _checkForUpdate() async {
    try {
      final info = await InAppUpdate.checkForUpdate();

      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      print("Error buscando actualizaciones: $e");
    }
  }

  // ignore: unused_field
  bool _isLoading = false;

  Future<void> _handleLogin() async {
    setState(() => _isLoading = true);

    try {
      final token = await _apiService.login(
        _userController.text,
        _passwordController.text,
      );
      await SessionService.saveToken(token);
      _enviarTokenFCM(token);
      if (mounted) {
        Provider.of<WebSocketProvider>(context, listen: false).connect(token);
      }

      Map<String, dynamic> decodedToken = JwtDecoder.decode(token);

      // Extrae el rol. Asume que el campo del rol en el token se llama 'rol'.
      final String userRole = decodedToken['rol'] ?? 'USUARIO';

      if (mounted) {
        setState(() => _isLoading = false);

        Widget homeScreen;
        // Decide a qué pantalla navegar según el rol
        if (userRole == 'CONDUCTOR') {
          homeScreen = DriverHomeScreen(token: token);
        } else {
          homeScreen = PassengerHomeScreen(token: token);
        }

        // Usa pushReplacement para que el usuario no pueda volver a la pantalla de login
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => homeScreen),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        NotificationService.showError(context, message: e.toString());
      }
    }
  }

  Future<void> _enviarTokenFCM(String jwtToken) async {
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
        print("Error al enviar el token FCM durante el login: $e");
      }
    } else {
      print(
        "Plataforma no soportada para FCM (probablemente web/desktop). Omitiendo envío de token.",
      );
    }
  }

  void _mostrarDialogoRecuperacion() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Row(
          children: [
            Icon(Icons.help_outline, color: Colors.orange),
            SizedBox(width: 8),
            Text('Recuperar Clave', style: TextStyle(fontSize: 18)),
          ],
        ),
        content: const Text(
          'Por políticas de seguridad corporativa, la recuperación de contraseñas debe ser gestionada por el administrador.\n\n¿Deseas contactarlo ahora por WhatsApp?',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
            ), // Color oficial de WhatsApp
            icon: const Icon(Icons.chat, color: Colors.white, size: 18),
            label: const Text(
              'Contactar',
              style: TextStyle(color: Colors.white),
            ),
            onPressed: () async {
              Navigator.pop(context);

              const numeroAdmin = "573102123865";
              const mensaje =
                  "Hola, necesito restablecer mi contraseña en la app de Logística y Transporte. Mi usuario/cédula es: ";

              final url = Uri.parse(
                "https://wa.me/$numeroAdmin?text=${Uri.encodeComponent(mensaje)}",
              );

              try {
                final lanzado = await launchUrl(
                  url,
                  mode: LaunchMode.externalApplication,
                );

                if (!lanzado) {
                  throw Exception('No se pudo abrir');
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'No se pudo abrir WhatsApp. Contacte al administrador al +573102123865',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFf0f2f5),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Container(
              padding: const EdgeInsets.all(25.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    // ignore: deprecated_member_use
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LogoWidget(),
                  const SizedBox(height: 20),
                  const Text(
                    'Acceder',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),

                  const SizedBox(height: 30),
                  CustomTextField(
                    icon: Icons.abc,
                    controller: _userController,
                    hintText: 'Usuario',
                    validator: (v) {
                      return null;
                    },
                    keyboardType: TextInputType.name,
                  ),
                  const SizedBox(height: 15),
                  CustomTextField(
                    icon: Icons.abc,
                    controller: _passwordController,
                    hintText: 'Contraseña',
                    isPassword: true,
                    validator: (v) {
                      return null;
                    },
                    keyboardType: TextInputType.visiblePassword,
                  ),
                  const SizedBox(height: 25),
                  CustomButton(text: 'Acceder', onPressed: _handleLogin),

                  const SizedBox(height: 15),
                  CustomButton(
                    text: 'Crear cuenta Conductor',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const RegisterConductorScreen(rol: 'CONDUCTOR'),
                        ),
                      );
                    },
                    color: const Color(0xFF20c997), // Color secundario
                  ),
                  const SizedBox(height: 10),
                  CustomButton(
                    text: 'Crear cuenta Usuario',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const RegisterPasajeroScreen(rol: 'USUARIO'),
                        ),
                      );
                    },
                    color: const Color(0xFF20c997), // Color secundario
                  ),
                  const SizedBox(height: 15),
                  TextButton(
                    onPressed: _mostrarDialogoRecuperacion,
                    child: const Text(
                      '¿Olvidaste tu contraseña?',
                      style: TextStyle(
                        color: Colors.blueGrey,
                        decoration: TextDecoration.underline,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

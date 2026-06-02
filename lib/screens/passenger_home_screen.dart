import 'package:flutter/material.dart';

import 'package:logistica_transporte/providers/websocket_provider.dart';
import 'package:logistica_transporte/screens/fixed_trip_screen.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/services/session_service.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:provider/provider.dart';
import 'package:logistica_transporte/screens/screens.dart';
import 'package:logistica_transporte/widgets/widgets.dart';
import 'package:logistica_transporte/widgets/change_password_dialog.dart';

// CAMBIO: Convertido a StatefulWidget
class PassengerHomeScreen extends StatefulWidget {
  final String token;
  const PassengerHomeScreen({super.key, required this.token});

  @override
  State<PassengerHomeScreen> createState() => _PassengerHomeScreenState();
}

class _PassengerHomeScreenState extends State<PassengerHomeScreen> {
  String _userName = 'Cargando...';
  String _userRole = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // NUEVO: Lógica para decodificar el token y obtener los datos
  void _loadUserData() {
    try {
      Map<String, dynamic> decodedToken = JwtDecoder.decode(widget.token);
      setState(() {
        _userName =
            decodedToken['nombreCompleto'] ?? decodedToken['sub'] ?? 'Usuario';
        _userRole = decodedToken['rol'] ?? 'Sin rol';
      });
    } catch (e) {
      setState(() {
        _userName = 'Error de Token';
        _userRole = '';
      });
    }
  }

  Future<void> _handleLogout() async {
    // Desconectamos el WebSocket si está activo
    Provider.of<WebSocketProvider>(context, listen: false).disconnect();
    // Eliminamos el token guardado en el dispositivo
    await SessionService.deleteToken();

    if (mounted) {
      // Navegamos al Login y eliminamos todas las pantallas anteriores
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
    }
  }

  Future<void> _mostrarDialogoCambiarClave() async {
    final bool? exito = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // El usuario debe tocar cancelar o guardar
      builder: (context) => ChangePasswordDialog(token: widget.token),
    );

    if (exito == true && mounted) {
      NotificationService.showSuccess(
        context,
        message: 'Clave actualizada. Por seguridad, inicia sesión nuevamente.',
      );
      // Lo sacamos de la app obligatoriamente
      await Future.delayed(const Duration(seconds: 2));
      _handleLogout();
    }
  }

  void _showTripTypeSelection() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: const Text(
            '¿Qué tipo de viaje deseas?',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          children: [
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              onPressed: () {
                Navigator.pop(context); // Cerrar diálogo
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FixedTripScreen(token: widget.token),
                  ),
                );
              },
              child: const Row(
                children: [
                  Icon(Icons.work, color: Colors.blue),
                  SizedBox(width: 10),
                  Text(
                    'Viaje Fijo (Solo Transporte)',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
            const Divider(),
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              onPressed: () {
                Navigator.pop(context); // Cerrar diálogo
                _navigateToCreateRequest(isOccasional: true); // Ocasional
              },
              child: const Row(
                children: [
                  Icon(Icons.explore, color: Colors.orange),
                  SizedBox(width: 10),
                  Text(
                    'Viaje Ocasional (Completo)',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _navigateToCreateRequest({required bool isOccasional}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateRequestScreen(
          token: widget.token,
          isOccasional: isOccasional,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // CAMBIO: AppBar actualizada con la info del usuario y botón de logout
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_userName, style: const TextStyle(fontSize: 18)),
            Text(
              _userRole,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Opciones',
            onSelected: (value) {
              if (value == 'cambiar_clave') {
                _mostrarDialogoCambiarClave();
              } else if (value == 'cerrar_sesion') {
                _handleLogout();
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                const PopupMenuItem<String>(
                  value: 'cambiar_clave',
                  child: Row(
                    children: [
                      Icon(Icons.lock_reset, color: Colors.blueGrey),
                      SizedBox(width: 8),
                      Text('Cambiar Contraseña'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'cerrar_sesion',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Colors.red),
                      SizedBox(width: 8),
                      Text(
                        'Cerrar Sesión',
                        style: TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      // El cuerpo de la pantalla se mantiene igual
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const LogoWidget(),
              const SizedBox(height: 80),
              CustomButton(
                text: 'Crear Nueva Solicitud',
                onPressed: _showTripTypeSelection,
              ),
              const SizedBox(height: 40),
              CustomButton(
                text: 'Ver Mis Solicitudes',
                color: const Color(0xFF20c997),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          MyRequestsScreen(token: widget.token),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:gramalote_movil/screens/screens.dart';
import 'package:gramalote_movil/services/notification_service.dart';
import 'package:gramalote_movil/widgets/widgets.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

import '../api/api_service.dart';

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
    super.dispose();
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

      // --- NUEVA LÓGICA PARA VERIFICAR EL ROL DEL USUARIO ---
      // Decodifica el token para leer su contenido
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFf0f2f5), // Fondo gris claro
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            // Permite hacer scroll si el teclado es grande
            padding: const EdgeInsets.all(20.0),
            child: Container(
              padding: const EdgeInsets.all(25.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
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
                    controller: _userController,
                    hintText: 'Usuario',
                  ),
                  const SizedBox(height: 15),
                  CustomTextField(
                    controller: _passwordController,
                    hintText: 'Contraseña',
                    isPassword: true,
                  ),
                  const SizedBox(height: 25),
                  CustomButton(text: 'Acceder', onPressed: _handleLogin),
                  const SizedBox(height: 15),
                  CustomButton(
                    text: 'Crear cuenta Conductor',
                    onPressed: () {},
                    color: const Color(0xFF20c997), // Color secundario
                  ),
                  const SizedBox(height: 10),
                  CustomButton(
                    text: 'Crear cuenta Usuario',
                    onPressed: () {},
                    color: const Color(0xFF20c997), // Color secundario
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

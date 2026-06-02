import 'package:flutter/material.dart';
import 'package:logistica_transporte/firebase_options.dart';
import 'package:logistica_transporte/providers/websocket_provider.dart';
import 'package:logistica_transporte/screens/screens.dart';
import 'package:provider/provider.dart';

// --- INICIO DE IMPORTS DE FIREBASE ---
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:logistica_transporte/services/notification_service.dart';

@pragma('vm:entry-point')
Future<void> _backgroundHandler(RemoteMessage message) async {
  await firebaseMessagingBackgroundHandler(message);
}

Future<void> main() async {
  // --- INICIO DE INICIALIZACIÓN DE FIREBASE (PUNTO 2) ---
  // Asegura que todos los bindings estén listos antes de inicializar Firebase
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa Firebase usando el archivo firebase_options.dart
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Registramos el manejador de background
  FirebaseMessaging.onBackgroundMessage(_backgroundHandler);

  // Inicializamos nuestro servicio (pide permisos y activa listeners)
  await FirebaseMessagingService.instance.init();
  // --- FIN DE INICIALIZACIÓN DE FIREBASE ---

  // Tu lógica de Provider original se mantiene intacta
  runApp(
    ChangeNotifierProvider(
      create: (_) => WebSocketProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const Color colorPrimario = Color(0xFF2E7D32);
    const Color colorSecundario = Color(0xFFFFC107);

    final ThemeData theme = ThemeData(
      // Esquema de colores principal
      colorScheme: ColorScheme.fromSeed(
        seedColor: colorPrimario,
        primary: colorPrimario,
        secondary: colorSecundario,

        brightness: Brightness.light, // Tema claro por defecto
      ),

      // Estilo de la AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: colorPrimario, // AppBar usa el color primario
        foregroundColor: Colors.white, // Texto e iconos blancos en la AppBar
        elevation: 4.0, // Sombra sutil
        centerTitle: true,
      ),

      // Estilo de botones elevados
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorPrimario, // Botones usan color primario
          foregroundColor: Colors.white, // Texto blanco
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0), // Bordes redondeados
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        ),
      ),

      // Estilo para la barra de navegación inferior
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor:
            colorPrimario, // Icono seleccionado usa color primario
        unselectedItemColor: Colors.grey.shade600,
        showUnselectedLabels: false,
      ),

      useMaterial3: true,
    );
    // --- FIN Definición del Tema ---

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Logística y Transporte',
      theme: theme, // <<<--- APLICAMOS EL TEMA
      home: const AuthCheckScreen(), // Tu pantalla de inicio original
    );
  }
}

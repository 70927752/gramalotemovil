import 'package:flutter/material.dart';
import 'package:logistica_transporte/api/api_service.dart';
import 'package:logistica_transporte/services/notification_service.dart';
import 'package:logistica_transporte/widgets/change_password_dialog.dart';
import 'package:logistica_transporte/providers/websocket_provider.dart';
import 'package:logistica_transporte/screens/screens.dart';
import 'package:logistica_transporte/services/session_service.dart';
import 'package:logistica_transporte/widgets/driver_status_widget.dart';
import 'package:logistica_transporte/widgets/widgets.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:provider/provider.dart';

class DriverHomeScreen extends StatefulWidget {
  final String token;
  const DriverHomeScreen({super.key, required this.token});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen>
    with WidgetsBindingObserver {
  final ApiService _apiService = ApiService(); // Instancia del servicio
  int _selectedIndex = 0;
  late final List<Widget> _pages;
  String _userName = '';
  String _userRole = '';
  bool _isCheckingTrip = true; // Para mostrar un indicador de carga inicial

  @override
  void initState() {
    super.initState();
    _loadUserData();

    WidgetsBinding.instance.addObserver(this);

    // Inicializamos las páginas
    _pages = [
      DriverStatusWidget(token: widget.token),
      TripHistoryScreen(token: widget.token),
    ];

    // Ejecutamos lógica después del renderizado inicial
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 1. Conectar WebSocket
      Provider.of<WebSocketProvider>(
        context,
        listen: false,
      ).connect(widget.token);

      // 2. VERIFICAR VIAJE ACTIVO (NUEVA LÓGICA)
      _checkActiveTrip();
    });
  }

  @override
  void dispose() {
    // 3. ELIMINAR EL OBSERVADOR AL CERRAR LA PANTALLA
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // 4. DETECTAR CUANDO LA APP VUELVE DEL SEGUNDO PLANO (RESUMED)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print("La app volvió a primer plano. Verificando viaje activo...");
      _checkActiveTrip();
    }
  }

  // 5. NUEVA LÓGICA DE VERIFICACIÓN OPTIMIZADA
  Future<void> _checkActiveTrip() async {
    if (!mounted) return;
    setState(() => _isCheckingTrip = true);

    try {
      // Llamamos al nuevo endpoint súper ligero
      final int? viajeActivoId = await _apiService.getViajeActivo(widget.token);

      if (viajeActivoId != null && mounted) {
        // Si hay viaje activo, lo mandamos directo al detalle
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                TripDetailsScreen(token: widget.token, viajeId: viajeActivoId),
          ),
        ).then((_) {
          // Cuando regrese (por ejemplo si finalizó el viaje), recargamos para mostrar su estado libre
          _checkActiveTrip();
        });
      }
    } catch (e) {
      print("Error verificando viaje activo: $e");
    } finally {
      if (mounted) {
        setState(() => _isCheckingTrip = false);
      }
    }
  }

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

  Future<void> _mostrarDialogoCambiarClave() async {
    final bool? exito = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // Obliga al usuario a usar los botones
      builder: (context) => ChangePasswordDialog(token: widget.token),
    );

    if (exito == true && mounted) {
      // El NotificationService se muestra en el dialog, pero reforzamos aquí
      NotificationService.showSuccess(
        context,
        message: 'Clave actualizada. Por seguridad, inicia sesión nuevamente.',
      );

      // Esperamos un momento para que lea el mensaje y lo sacamos
      await Future.delayed(const Duration(seconds: 2));
      _handleLogout();
    }
  }

  Future<void> _handleLogout() async {
    Provider.of<WebSocketProvider>(context, listen: false).disconnect();
    await SessionService.deleteToken();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Si estamos verificando el viaje, mostramos carga para evitar parpadeos
    if (_isCheckingTrip) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0 ? 'Estado Actual' : 'Historial de Viajes',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _userName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(_userRole, style: const TextStyle(fontSize: 10)),
                ],
              ),
            ),
          ),
          // --- NUEVO MENÚ DESPLEGABLE (Reemplaza al IconButton anterior) ---
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Opciones de Cuenta',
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
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_car_outlined),
            label: 'Estado',
            activeIcon: Icon(Icons.directions_car_rounded),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_outlined),
            label: 'Historial',
            activeIcon: Icon(Icons.history_rounded),
          ),
        ],
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.green.shade800,
        unselectedItemColor: Colors.grey.shade600,
        showUnselectedLabels: false,
      ),
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:gramalote_movil/models/estado_operaciones.dart';
import 'package:gramalote_movil/models/vehiculo_turno.dart';
import 'package:gramalote_movil/models/viaje_conductor.dart';
import 'package:gramalote_movil/screens/trip_history_screen.dart';
import 'package:gramalote_movil/widgets/driver_status_widget.dart';
import 'package:gramalote_movil/widgets/widgets.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';

class DriverHomeScreen extends StatefulWidget {
  final String token;
  const DriverHomeScreen({super.key, required this.token});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;

  StompClient? stompClient;
  String _turnoStatus = "Conectando al turnero...";
  String? _driverName;

  @override
  void initState() {
    super.initState();
    Map<String, dynamic> decodedToken = JwtDecoder.decode(widget.token);
    _driverName = decodedToken['nombreCompleto'];

    _pages = [
      DriverStatusWidget(token: widget.token, turnoStatus: ''),
      TripHistoryScreen(token: widget.token),
    ];
    _connectToWebSocket();
  }

  // ignore: unused_element
  void _onStompConnect(StompFrame frame) {
    print("✅ CONECTADO AL WEBSOCKET");
    stompClient?.subscribe(
      destination: '/topic/turnos',
      callback: (StompFrame frame) {
        if (frame.body != null) {
          print("✅ MENSAJE RECIBIDO DEL TURNERO:");
          print(frame.body);
          final data = EstadoOperaciones.fromJson(jsonDecode(frame.body!));

          setState(() {
            _turnoStatus = _findMyTurno(data);

            _pages[0] = DriverStatusWidget(
              token: widget.token,
              turnoStatus: _turnoStatus,
            );
          });
        }
      },
    );
  }

  String _findMyTurno(EstadoOperaciones data) {
    if (_driverName == null) return "Error: Nombre no encontrado";
    print("--- Buscando al conductor: '$_driverName' ---");
    // Juntamos todas las listas de vehículos en una sola
    final todosLosVehiculos = [
      ...data.turnosCamionetas,
      ...data.camionetasEnServicio,
      ...data.turnosBuses,
      ...data.busesEnServicio,
    ];

    for (var vehiculo in todosLosVehiculos) {
      print("Comparando con: '${vehiculo.conductor}'");
    }

    final miVehiculo = todosLosVehiculos.firstWhere(
      (v) => v.conductor == _driverName,
      orElse: () => ViajeConductor(
        viajeId: -1,
        estado: '',
        placaVehiculo: '',
      ).toVehiculoTurno(),
    );

    if (miVehiculo.placa.isEmpty) {
      return "Fuera de turno";
    }

    if (miVehiculo.turno != null) {
      print("✅ Conductor encontrado en Turno #${miVehiculo.turno}");
      return "Turno #${miVehiculo.turno}";
    } else {
      print("✅ Conductor encontrado, pero está en servicio.");
      return "En Servicio";
    }
  }

  void _connectToWebSocket() {
    stompClient = StompClient(
      config: StompConfig(
        url: 'ws://192.168.25.127:8080/ws/operaciones',
        onConnect: _onStompConnect,
        onWebSocketError: (dynamic error) =>
            print("❌ ERROR DE WEBSOCKET: ${error.toString()}"),
        stompConnectHeaders: {'Authorization': 'Bearer ${widget.token}'},
        webSocketConnectHeaders: {'Authorization': 'Bearer ${widget.token}'},
      ),
    );
    stompClient!.activate();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0 ? 'Estado Actual' : 'Historial de Viajes',
        ),
      ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.drive_eta), label: ''),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Historial',
          ),
        ],
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

extension ViajeConductorExtension on ViajeConductor {
  VehiculoTurno toVehiculoTurno() {
    return VehiculoTurno(placa: '', conductor: '');
  }
}

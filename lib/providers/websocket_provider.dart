import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:logistica_transporte/models/estado_operaciones.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';

class WebSocketProvider with ChangeNotifier {
  String? driverName;
  StompClient? _stompClient;
  EstadoOperaciones? _estadoOperaciones;
  bool _conectado = false;

  EstadoOperaciones? get estado => _estadoOperaciones;
  bool get isConnected => _conectado;

  void connect(String token) {
    // Evita reconexiones si ya está conectado
    if (_stompClient != null && _stompClient!.connected) return;
    final decodedToken = JwtDecoder.decode(token);
    driverName = decodedToken['nombreCompleto'] ?? decodedToken['sub'];

    final String websocketUrl = 'http://31.97.98.223:8080/ws';

    _stompClient = StompClient(
      config: StompConfig(
        url: websocketUrl,
        onConnect: _onConnect,
        onWebSocketError: (dynamic error) =>
            print("❌ ERROR DE WEBSOCKET: $error"),
        stompConnectHeaders: {'Authorization': 'Bearer $token'},
        webSocketConnectHeaders: {'Authorization': 'Bearer $token'},
        useSockJS: true,
      ),
    );
    _stompClient!.activate();
  }

  void _onConnect(StompFrame frame) {
    _conectado = true;
    print('✅ Conectado al WebSocket (Provider)');

    _stompClient?.subscribe(
      destination: '/topic/turnos',
      callback: (frame) {
        print(">>> Mensaje recibido en /topic/turnos");
        if (frame.body != null) {
          print('ℹ️ Estado ACTUALIZADO desde /topic/turnos');
          try {
            _estadoOperaciones = EstadoOperaciones.fromJson(
              jsonDecode(frame.body!),
            );
            print('ℹ️ Estado actualizado desde WebSocket');
            // Y lo ponemos aquí, para notificar CADA VEZ que llega un mensaje.
            notifyListeners();
          } catch (e, stackTrace) {
            print(">>> ERROR parseando mensaje de /topic/turnos: $e");
            print(">>> StackTrace: $stackTrace");
          }
        } else {
          print(">>> Mensaje recibido en /topic/turnos SIN body.");
        }
      },
    );

    // Suscripción a la cola privada para estado inicial
    _stompClient?.subscribe(
      destination: '/user/queue/turnos',
      callback: (frame) {
        print(">>> Mensaje recibido en /user/queue/turnos");
        if (frame.body != null) {
          try {
            _estadoOperaciones = EstadoOperaciones.fromJson(
              jsonDecode(frame.body!),
            );
            print('ℹ️ Estado inicial recibido');
            // Y también aquí.
            notifyListeners();
          } catch (e, stackTrace) {
            print(">>> ERROR parseando mensaje de /user/queue/turnos: $e");
            print(">>> StackTrace: $stackTrace");
          }
        } else {
          print(">>> Mensaje recibido en /user/queue/turnos SIN body.");
        }
      },
    );
    print(">>> Enviando petición a /app/request/turnos");
    _stompClient?.send(destination: '/app/request/turnos');
    notifyListeners();
  }

  void disconnect() {
    _stompClient?.deactivate();
    _conectado = false;
    print('🔌 Desconectado del WebSocket');
    notifyListeners();
  }
}

import 'dart:convert';
import 'package:gramalote_movil/models/snack.dart';
import 'package:gramalote_movil/models/solicitud.dart';
import 'package:gramalote_movil/models/viaje_conductor.dart';
import 'package:gramalote_movil/models/viaje_detalle.dart';
import 'package:http/http.dart' as http;
import 'package:gramalote_movil/models/geocerca.dart';
import 'package:gramalote_movil/models/usuario.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
// ignore: unused_import
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SolicitudRequest {
  final bool requiereTransporte;
  final bool requiereAlojamiento;
  final bool requiereSnacks;
  final int? puntoRecogidaId;
  final int? puntoLlegadaId;
  final String? fechaViaje;
  final String? horaViaje;
  final String? fechaIngresoHotel;
  final String? fechaSalidaHotel;
  final List<int> pasajerosIds;
  final String? observaciones;
  final List<Map<String, int>>? snacksDetalle;

  SolicitudRequest({
    required this.requiereTransporte,
    required this.requiereAlojamiento,
    required this.requiereSnacks,
    this.puntoRecogidaId,
    this.puntoLlegadaId,
    this.fechaViaje,
    this.horaViaje,
    this.fechaIngresoHotel,
    this.fechaSalidaHotel,
    required this.pasajerosIds,
    this.observaciones,
    this.snacksDetalle,
  });

  Map<String, dynamic> toJson() => {
    'requiereTransporte': requiereTransporte,
    'requiereAlojamiento': requiereAlojamiento,
    'requiereSnacks': requiereSnacks,
    'puntoRecogidaId': puntoRecogidaId,
    'puntoLlegadaId': puntoLlegadaId,
    'fechaViaje': fechaViaje,
    'horaViaje': horaViaje,
    'fechaIngresoHotel': fechaIngresoHotel,
    'fechaSalidaHotel': fechaSalidaHotel,
    'pasajerosIds': pasajerosIds,
    'observaciones': observaciones,
    if (snacksDetalle != null) 'snacksDetalle': snacksDetalle,
  };
}

class ApiService {
  //casa
  //static const String _baseUrl = 'http://192.168.26.138:8080/api';
  //oficina
  static const String _baseUrl = 'http://192.168.25.127:8080/api';

  //login
  Future<String> login(String username, String password) async {
    final response = await http.post(
      Uri.parse(
        '$_baseUrl/auth/login',
      ), // Asumiendo que esta es tu ruta de login
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(<String, String>{
        'usuario': username,
        'clave': password,
      }),
    );

    if (response.statusCode == 200) {
      // Si el login es exitoso, el backend devuelve un JSON con el token
      final Map<String, dynamic> responseBody = jsonDecode(response.body);
      final String token =
          responseBody['token']; // Ajusta 'token' al nombre de tu campo
      return token;
    } else {
      // Si falla, lanza un error con el mensaje del backend
      throw Exception('Fallo al iniciar sesión: ${response.body}');
    }
  }

  // Obtiene todas las geocercas
  Future<List<Geocerca>> getGeocercas(String token) async {
    final response = await http.get(
      // Cambiamos 'pasajero' por 'conductor' para usar la nueva ruta
      Uri.parse('$_baseUrl/conductor/geocercas'), // <-- RUTA CORREGIDA
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Geocerca.fromJson(item)).toList();
    } else {
      throw Exception('Fallo al cargar las geocercas');
    }
  }

  // Obtiene todos los usuarios y filtra por el rol "PASAJERO"
  Future<List<Usuario>> getPasajeros(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/pasajero/usuarios'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body
          .map((dynamic item) => Usuario.fromJson(item))
          .where((usuario) => usuario.rol == 'PASAJERO')
          .toList();
    } else {
      throw Exception('Fallo al cargar los usuarios');
    }
  }

  Future<void> crearSolicitud(String token, SolicitudRequest solicitud) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/solicitudes'),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(solicitud.toJson()),
    );

    if (response.statusCode != 201) {
      // 201 Created es el código de éxito
      throw Exception('Fallo al crear la solicitud: ${response.body}');
    }
    // No necesitamos devolver nada si fue exitoso
  }

  Future<List<Solicitud>> getMisSolicitudes(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/solicitudes/mis-solicitudes'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Solicitud.fromJson(item)).toList();
    } else {
      //throw Exception('Fallo al cargar las solicitudes');
      throw Exception(
        'Fallo al cargar las solicitudes. Código: ${response.statusCode}, Mensaje: ${response.body}',
      );
    }
  }

  Future<List<Snack>> getSnacks(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/pasajero/snacks'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Snack.fromJson(item)).toList();
    } else {
      throw Exception('Fallo al cargar los snacks');
    }
  }

  Future<List<ViajeConductor>> getMisViajes(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/conductor/viajes'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => ViajeConductor.fromJson(item)).toList();
    } else {
      throw Exception('Fallo al cargar los viajes');
    }
  }

  Future<ViajeDetalle> getViajeDetalle(String token, int viajeId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/conductor/viajes/$viajeId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return ViajeDetalle.fromJson(jsonDecode(response.body));
    } else {
      print('Error en la API: Código ${response.statusCode}');
      print('Cuerpo de la respuesta: ${response.body}');
      throw Exception('Fallo al cargar el detalle del viaje');
    }
  }

  Future<void> iniciarViaje(String token, int viajeId) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/conductor/viajes/$viajeId/iniciar'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 200) {
      throw Exception('Fallo al iniciar el viaje: ${response.body}');
    }
  }

  Future<void> finalizarViaje(String token, int viajeId) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/conductor/viajes/$viajeId/finalizar'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 200) {
      throw Exception('Fallo al finalizar el viaje: ${response.body}');
    }
  }

  Future<PolylineResult> getDirections(
    String origin,
    String destination,
    String apiKey,
  ) async {
    final polylinePoints = PolylinePoints();

    final result = await polylinePoints.getRouteBetweenCoordinates(
      googleApiKey: apiKey, // El API Key ahora se pasa aquí
      request: PolylineRequest(
        origin: PointLatLng(
          double.parse(origin.split(',')[0]),
          double.parse(origin.split(',')[1]),
        ),
        destination: PointLatLng(
          double.parse(destination.split(',')[0]),
          double.parse(destination.split(',')[1]),
        ),
        mode: TravelMode.driving, // Modo de viaje
      ),
    );

    return result;
  }

  Future<List<Solicitud>> getPendingRequests(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/conductor/solicitudes/pendientes'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Solicitud.fromJson(item)).toList();
    } else {
      throw Exception('Fallo al cargar las solicitudes pendientes');
    }
  }

  // Llama al nuevo endpoint para reiniciar y anexar solicitudes a un viaje
  Future<void> reiniciarYAnexarViaje(
    String token,
    int viajeId,
    List<int> solicitudIds,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/viajes/$viajeId/reiniciar'),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'solicitudIds': solicitudIds}),
    );

    if (response.statusCode != 200) {
      throw Exception('Fallo al reiniciar el viaje: ${response.body}');
    }
  }

  Future<void> reabrirYAnexarPunto(
    String token,
    int viajeId,
    int nuevoPuntoLlegadaId,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/conductor/viajes/$viajeId/anexar-punto'),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'puntoLlegadaId': nuevoPuntoLlegadaId}),
    );

    if (response.statusCode != 200) {
      throw Exception('Fallo al anexar el nuevo punto: ${response.body}');
    }
  }
}

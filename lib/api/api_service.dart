import 'dart:convert';
import 'package:logistica_transporte/config/environment.dart';
import 'package:logistica_transporte/models/area.dart';
import 'package:logistica_transporte/models/empresa.dart';
import 'package:logistica_transporte/models/snack.dart';
import 'package:logistica_transporte/models/solicitud.dart';
import 'package:logistica_transporte/models/vehiculo_conductor_detalle.dart';
import 'package:logistica_transporte/models/viaje_conductor.dart';
import 'package:logistica_transporte/models/viaje_detalle.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_transporte/models/geocerca.dart';
import 'package:logistica_transporte/models/usuario.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
// ignore: unused_import
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SolicitudRequest {
  final String? tipoSolicitud;
  final bool requiereTransporte;
  final bool requiereAlojamiento;
  final bool requiereSnacks;
  final bool? esTransporteFijo;
  final int? puntoRecogidaId;
  final int? puntoLlegadaId;
  final String? fechaViaje;
  final String? horaViaje;
  final String? fechaIngresoHotel;
  final String? fechaSalidaHotel;
  final List<int> pasajerosIds;
  final String? observaciones;
  final Map<String, int>? detalleSnacks;
  final String? direccionRecogidaManual;
  final String? direccionLlegadaManual;
  final Map<String, int>? pasajerosPorArea;

  SolicitudRequest({
    this.tipoSolicitud,
    required this.requiereTransporte,
    required this.requiereAlojamiento,
    required this.requiereSnacks,
    this.esTransporteFijo,
    this.puntoRecogidaId,
    this.puntoLlegadaId,
    this.fechaViaje,
    this.horaViaje,
    this.fechaIngresoHotel,
    this.fechaSalidaHotel,
    required this.pasajerosIds,
    this.observaciones,
    this.detalleSnacks,
    this.direccionRecogidaManual,
    this.direccionLlegadaManual,
    this.pasajerosPorArea,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'tipoSolicitud': tipoSolicitud,
      'requiereTransporte': requiereTransporte,
      'requiereAlojamiento': requiereAlojamiento,
      'requiereSnacks': requiereSnacks,
      'esTransporteFijo': esTransporteFijo,
      'puntoRecogidaId': puntoRecogidaId,
      'puntoLlegadaId': puntoLlegadaId,
      'fechaViaje': fechaViaje,
      'horaViaje': horaViaje,
      'fechaIngresoHotel': fechaIngresoHotel,
      'fechaSalidaHotel': fechaSalidaHotel,
      'pasajerosIds': pasajerosIds,
      'observaciones': observaciones,
      'pasajerosPorArea': pasajerosPorArea,
    };

    // ✅ CORRECCIÓN: Enviamos el mapa directamente.
    // Spring Boot verá: "detalleSnacks": { "1": 5, "2": 3 }
    if (direccionRecogidaManual != null &&
        direccionRecogidaManual!.isNotEmpty) {
      data['direccionRecogidaManual'] = direccionRecogidaManual;
    }

    if (direccionLlegadaManual != null && direccionLlegadaManual!.isNotEmpty) {
      data['direccionLlegadaManual'] = direccionLlegadaManual;
    }
    // --------------------------------

    // Limpieza de datos opcionales
    if (puntoRecogidaId != null) data['puntoRecogidaId'] = puntoRecogidaId;
    if (puntoLlegadaId != null) data['puntoLlegadaId'] = puntoLlegadaId;

    if (fechaViaje != null && fechaViaje!.isNotEmpty) {
      data['fechaViaje'] = fechaViaje;
    }
    if (horaViaje != null && horaViaje!.isNotEmpty) {
      data['horaViaje'] = horaViaje;
    }

    if (fechaIngresoHotel != null && fechaIngresoHotel!.isNotEmpty) {
      data['fechaIngresoHotel'] = fechaIngresoHotel;
    }

    if (fechaSalidaHotel != null && fechaSalidaHotel!.isNotEmpty) {
      data['fechaSalidaHotel'] = fechaSalidaHotel;
    }

    if (detalleSnacks != null && detalleSnacks!.isNotEmpty) {
      data['detalleSnacks'] = detalleSnacks;
    } else {
      if (requiereSnacks) {
        data['detalleSnacks'] = {};
      }
    }

    return data;
  }
}

class ApiService {
  static final String _baseUrl = AppConfig.baseUrl;
  Future<void> sendFCMToken(String token, String fcmToken) async {
    final url = Uri.parse('$_baseUrl/auth/actualizar-fcm-token');

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token',
      },
      // Enviamos el token en un JSON
      body: json.encode({'fcmToken': fcmToken}),
    );

    if (response.statusCode != 200) {
      // No lanzamos una excepción fatal, solo logueamos el error
      // para no bloquear el inicio de la app.
      print('Error al actualizar el token FCM: ${response.body}');
    } else {
      print('Token FCM actualizado en backend exitosamente.');
    }
  }

  //login
  Future<VehiculoConductorDetalle> getMiVehiculo(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/conductor/mi-vehiculo'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return VehiculoConductorDetalle.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Fallo al cargar la información del vehículo');
    }
  }

  Future<void> crearServicioConductor(
    String token,
    Map<String, dynamic> data,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/conductor/servicios'),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );
    if (response.statusCode != 201) {
      throw Exception('Fallo al crear el servicio: ${response.body}');
    }
  }

  Future<String> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/login'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(<String, String>{
        'usuario': username,
        'clave': password,
      }),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> responseBody = jsonDecode(response.body);
      return responseBody['token'];
    } else {
      throw Exception('Fallo al iniciar sesión: ${response.body}');
    }
  }

  // Obtiene todas las geocercas
  Future<List<Geocerca>> getGeocercas(String token) async {
    final response = await http.get(
      // Cambiamos 'pasajero' por 'conductor' para usar la nueva ruta
      Uri.parse('$_baseUrl/shared/geocercas'), // <-- RUTA CORREGIDA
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
          .where(
            (usuario) => usuario.rol == 'USUARIO' || usuario.rol == 'PASAJERO',
          ) // Aceptamos ambos roles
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

  Future<List<Area>> getAreas() async {
    final response = await http.get(Uri.parse('$_baseUrl/admin/areas'));

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Area.fromJson(item)).toList();
    } else {
      print(
        'Error al cargar áreas: Status=${response.statusCode}, Body=${response.body}',
      );
      throw Exception('Fallo al cargar las áreas');
    }
  }

  Future<void> register(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 201) {
      // 201 = Created
      throw Exception('Fallo al registrar: ${response.body}');
    }
  }

  Future<List<Empresa>> getEmpresas() async {
    final response = await http.get(Uri.parse('$_baseUrl/admin/empresas'));

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Empresa.fromJson(item)).toList();
    } else {
      throw Exception('Fallo al cargar las empresas');
    }
  }

  Future<Map<String, dynamic>> crearServicioMultiPunto(
    String token,
    Map<String, dynamic> payload,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/conductor/servicios/multi-punto'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 201) {
      // 2. Decodifica el JSON de la respuesta y devuélvelo
      return jsonDecode(response.body);
    } else {
      // Lanza una excepción si algo salió mal
      throw Exception('Error al crear el servicio: ${response.body}');
    }
  }

  Future<List<Geocerca>> getSharedGeocercas(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/shared/geocercas'), // Apunta a la nueva ruta
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Geocerca.fromJson(item)).toList();
    } else {
      throw Exception('Fallo al cargar las geocercas compartidas');
    }
  }

  Future<List<Geocerca>> getGeocercasFijas(String token) async {
    final response = await http.get(
      Uri.parse(
        '$_baseUrl/shared/geocercas/fijas',
      ), // Endpoint nuevo del AdminController
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Geocerca.fromJson(item)).toList();
    } else {
      throw Exception(
        'Fallo al cargar geocercas fijas: ${response.statusCode}',
      );
    }
  }

  // Obtiene solo geocercas OCASIONALES (Para pasajeros/viajes ocasionales)
  Future<List<Geocerca>> getGeocercasOcasionales(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/shared/geocercas/ocasionales'), // Endpoint nuevo
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => Geocerca.fromJson(item)).toList();
    } else {
      throw Exception(
        'Fallo al cargar geocercas ocasionales: ${response.statusCode}',
      );
    }
  }

  //  ENDPOINT: Obtiene solo el ID del viaje activo (súper ligero)
  Future<int?> getViajeActivo(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/conductor/viajes/activo'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200 && response.body.isNotEmpty) {
      return int.parse(response.body); // Retorna el ID del viaje
    } else if (response.statusCode == 204) {
      return null; // No hay viaje activo
    } else {
      throw Exception('Fallo al verificar el viaje activo');
    }
  }

  // Nuevo método para cancelar solicitud con parámetro opcional de servicio
  Future<void> cancelarSolicitud(
    String token,
    int solicitudId, {
    String? servicio,
  }) async {
    // Construimos la URL base
    String urlString = '$_baseUrl/solicitudes/$solicitudId/cancelar';

    // Si especifican qué servicio quieren cancelar, lo añadimos a la URL
    if (servicio != null && servicio.isNotEmpty) {
      urlString += '?servicio=$servicio';
    }

    final response = await http.post(
      Uri.parse(urlString),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Fallo al cancelar la solicitud: ${response.body}');
    }
  }

  Future<void> editarSolicitud(
    String token,
    int solicitudId,
    SolicitudRequest solicitudActualizada,
  ) async {
    print(
      ">>> [FLUTTER] Iniciando petición PUT a la solicitud $solicitudId...",
    ); // Log de rastreo

    try {
      final response = await http
          .put(
            Uri.parse('$_baseUrl/solicitudes/$solicitudId'),
            headers: {
              'Content-Type': 'application/json; charset=UTF-8',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(solicitudActualizada.toJson()),
          )
          .timeout(
            const Duration(seconds: 15),
          ); // <-- Le damos máximo 15 segundos

      print(
        ">>> [FLUTTER] Respuesta recibida del servidor. Código: ${response.statusCode}",
      );

      if (response.statusCode != 200) {
        throw Exception('Fallo al editar la solicitud: ${response.body}');
      }
    } catch (e) {
      print(">>> [FLUTTER] Error capturado en API: $e");
      rethrow; // Re-lanzamos el error para que la pantalla apague el loading
    }
  }

  // --- CAMBIAR CONTRASEÑA ---
  Future<void> cambiarPassword(
    String token,
    String claveActual,
    String nuevaClave,
  ) async {
    final url = Uri.parse('$_baseUrl/auth/cambiar-password');
    final response = await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'claveActual': claveActual, 'nuevaClave': nuevaClave}),
    );

    if (response.statusCode != 200) {
      // Intentamos extraer el mensaje de error que manda Spring Boot
      String errorMessage = 'Error al cambiar la contraseña';
      try {
        final body = json.decode(utf8.decode(response.bodyBytes));
        if (body['error'] != null) {
          errorMessage = body['error'];
        }
      } catch (e) {
        // Fallback si no es JSON
      }
      throw Exception(errorMessage);
    }
  }
}

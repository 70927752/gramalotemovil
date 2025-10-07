import 'package:gramalote_movil/models/solicitud_simple.dart';

class ViajeDetalle {
  final int id;
  final String? estado;
  final String? placaVehiculo;
  final List<SolicitudSimple> solicitudes;

  ViajeDetalle({
    required this.id,
    required this.estado,
    required this.placaVehiculo,
    required this.solicitudes,
  });

  factory ViajeDetalle.fromJson(Map<String, dynamic> json) {
    var solicitudesList = json['solicitudes'] as List? ?? [];
    List<SolicitudSimple> solicitudes = solicitudesList
        .map((i) => SolicitudSimple.fromJson(i))
        .toList();

    return ViajeDetalle(
      id: json['id'],
      estado: json['estado'] ?? 'No definido',
      placaVehiculo: json['placaVehiculo'] ?? 'N/A',
      solicitudes: solicitudes,
    );
  }
}

// lib/models/vehiculo_turno.dart
class VehiculoTurno {
  final int? id; // ID del vehículo
  final int? viajeId; // ID del viaje si está en servicio
  final String placa;
  final int? turno;
  final String conductor;
  final String? conductorEmail;
  final String? estado;

  VehiculoTurno({
    required this.id,
    this.viajeId,
    required this.placa,
    this.turno,
    required this.conductor,
    this.conductorEmail,
    this.estado,
  });

  factory VehiculoTurno.fromJson(Map<String, dynamic> json) {
    return VehiculoTurno(
      id: json['id'] ?? 0,
      viajeId: json['viajeId'], // El backend debe enviar este campo
      placa: json['placa'] ?? 'N/A',
      turno: json['turno'],
      conductor: json['conductor'] ?? 'Sin asignar',
      conductorEmail: json['conductorEmail'],
      estado: json['estado'], // El backend debe enviar este campo
    );
  }
}

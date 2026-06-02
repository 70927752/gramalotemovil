// lib/models/vehiculo_conductor_detalle.dart
class VehiculoConductorDetalle {
  final int id;
  final String placa;
  final int capacidad;

  VehiculoConductorDetalle({
    required this.id,
    required this.placa,
    required this.capacidad,
  });

  // El método factory es el que convierte el JSON en un objeto Dart
  factory VehiculoConductorDetalle.fromJson(Map<String, dynamic> json) {
    return VehiculoConductorDetalle(
      // CORRECCIÓN: Si 'id' es nulo, usamos 0 como valor por defecto.
      id: json['id'] ?? 0,

      // CORRECCIÓN: Si 'placa' es nula, usamos 'N/A' como valor por defecto.
      placa: json['placa'] ?? 'N/A',

      // CORRECCIÓN: Si 'capacidad' es nula, usamos 0 como valor por defecto.
      capacidad: json['capacidad'] ?? 0,
    );
  }
}

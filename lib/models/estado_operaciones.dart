import 'package:logistica_transporte/models/vehiculo_turno.dart';

class EstadoOperaciones {
  final List<VehiculoTurno> turnosCamionetas;
  final List<VehiculoTurno> camionetasEnServicio;
  final List<VehiculoTurno> turnosBuses;
  final List<VehiculoTurno> busesEnServicio;

  EstadoOperaciones({
    required this.turnosCamionetas,
    required this.camionetasEnServicio,
    required this.turnosBuses,
    required this.busesEnServicio,
  });

  factory EstadoOperaciones.fromJson(Map<String, dynamic> json) {
    return EstadoOperaciones(
      turnosCamionetas: (json['turnosCamionetas'] as List? ?? [])
          .map((i) => VehiculoTurno.fromJson(i))
          .toList(),
      camionetasEnServicio: (json['camionetasEnServicio'] as List? ?? [])
          .map((i) => VehiculoTurno.fromJson(i))
          .toList(),
      turnosBuses: (json['turnosBuses'] as List? ?? [])
          .map((i) => VehiculoTurno.fromJson(i))
          .toList(),
      busesEnServicio: (json['busesEnServicio'] as List? ?? [])
          .map((i) => VehiculoTurno.fromJson(i))
          .toList(),
    );
  }
}

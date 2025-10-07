class Solicitud {
  final int id;
  final String tipo; // Cambiar a enum si se desea más robustez
  final String status;
  final String fechaCreacion;
  final String? observaciones;
  final String nombreUsuarioSolicitante;

  Solicitud({
    required this.id,
    required this.tipo,
    required this.status,
    required this.fechaCreacion,
    this.observaciones,
    required this.nombreUsuarioSolicitante,
  });

  factory Solicitud.fromJson(Map<String, dynamic> json) {
    return Solicitud(
      id: json['id'],
      tipo: json['tipo'],
      status: json['status'],
      fechaCreacion: json['fechaCreacion'],
      observaciones: json['observaciones'],
      nombreUsuarioSolicitante:
          json['nombreUsuarioSolicitante'] ?? 'No disponible',
    );
  }
}

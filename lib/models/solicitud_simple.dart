class SolicitudSimple {
  final int id;
  final String? puntoRecogida;
  final String? puntoLlegada;
  final String? nombreSolicitante;

  final double puntoRecogidaLat;
  final double puntoRecogidaLng;
  final double puntoLlegadaLat;
  final double puntoLlegadaLng;

  SolicitudSimple({
    required this.id,
    required this.puntoRecogida,
    required this.puntoLlegada,
    required this.nombreSolicitante,
    required this.puntoRecogidaLat,
    required this.puntoRecogidaLng,
    required this.puntoLlegadaLat,
    required this.puntoLlegadaLng,
  });

  factory SolicitudSimple.fromJson(Map<String, dynamic> json) {
    return SolicitudSimple(
      id: json['id'],
      puntoRecogida: json['puntoRecogida'] ?? 'Punto no especificado',
      puntoLlegada: json['puntoLlegada'] ?? 'Punto no especificado',
      nombreSolicitante: json['nombreSolicitante'] ?? 'Usuario no disponible',
      // Asumiendo que el backend enviará estos campos
      puntoRecogidaLat: json['puntoRecogidaLat'] ?? 0.0,
      puntoRecogidaLng: json['puntoRecogidaLng'] ?? 0.0,
      puntoLlegadaLat: json['puntoLlegadaLat'] ?? 0.0,
      puntoLlegadaLng: json['puntoLlegadaLng'] ?? 0.0,
    );
  }
}

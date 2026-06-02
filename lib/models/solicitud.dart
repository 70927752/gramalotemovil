class Solicitud {
  final int id;
  final String tipo;
  final String status;
  final String fechaCreacion;
  final String? observaciones;
  final String nombreUsuarioSolicitante;
  final bool esTransporteFijo;
  final String? nombreHotel;
  final String? ubicacionHotel;
  final String? numeroHabitacion;
  final String? codigoReserva;
  final String? fechaIngresoHotel;
  final String? fechaSalidaHotel;
  final int? cantidadSnacks;
  final Map<String, dynamic>? detalleSnacks;

  final int? pasajeros;
  final List<String>? nombresPasajeros;
  final Punto? puntoRecogida;
  final Punto? puntoLlegada;
  final String? direccionRecogidaManual;
  final String? direccionLlegadaManual;
  final String? fechaViaje; // "yyyy-MM-dd"
  final String? horaViaje;
  final int? nochesAlojamiento;

  Solicitud({
    required this.id,
    required this.tipo,
    required this.status,
    required this.fechaCreacion,
    this.observaciones,
    required this.nombreUsuarioSolicitante,
    this.esTransporteFijo = false,
    this.pasajeros,
    this.nombresPasajeros,
    this.puntoRecogida,
    this.puntoLlegada,
    this.direccionRecogidaManual,
    this.direccionLlegadaManual,
    this.fechaViaje,
    this.horaViaje,
    this.fechaIngresoHotel,
    this.fechaSalidaHotel,
    this.nochesAlojamiento,
    this.cantidadSnacks,
    this.detalleSnacks,
    this.nombreHotel,
    this.ubicacionHotel,
    this.numeroHabitacion,
    this.codigoReserva,
  });

  factory Solicitud.fromJson(Map<String, dynamic> json) {
    // Lógica para leer el mapa de snacks de forma segura
    Map<String, int> snacksMap = {};
    if (json['detalleSnacks'] != null && json['detalleSnacks'] is Map) {
      json['detalleSnacks'].forEach((key, value) {
        snacksMap[key.toString()] = int.tryParse(value.toString()) ?? 0;
      });
    }

    return Solicitud(
      id: json['id'],
      tipo: json['tipo'] ?? 'Tipo no definido',
      status: json['status'] ?? 'Estado no definido',
      fechaCreacion: json['fechaCreacion'] ?? '',
      observaciones: json['observaciones'],
      nombreUsuarioSolicitante: json['nombreUsuarioSolicitante'] ?? 'N/A',
      esTransporteFijo: json['esTransporteFijo'] ?? false,

      nombreHotel: json['nombreHotel'] as String?,
      ubicacionHotel: json['ubicacionHotel'] as String?,
      numeroHabitacion: json['numeroHabitacion'] as String?,
      codigoReserva: json['codigoReserva'] as String?,
      fechaIngresoHotel: json['fechaIngresoHotel'] as String?,
      fechaSalidaHotel: json['fechaSalidaHotel'] as String?,
      cantidadSnacks: json['cantidadSnacks'] as int?,
      detalleSnacks: json['detalleSnacks'] != null
          ? Map<String, dynamic>.from(json['detalleSnacks'])
          : null,

      // Transporte
      pasajeros: json['pasajeros'] != null
          ? int.tryParse(json['pasajeros'].toString())
          : null,

      // Extraemos la lista blindándola contra nulos o formatos extraños del servidor
      nombresPasajeros: (json['nombresPasajeros'] is List)
          ? List<String>.from(json['nombresPasajeros'].map((x) => x.toString()))
          : [],

      puntoRecogida: json['puntoRecogida'] != null
          ? Punto.fromJson(json['puntoRecogida'])
          : null,
      puntoLlegada: json['puntoLlegada'] != null
          ? Punto.fromJson(json['puntoLlegada'])
          : null,
      direccionRecogidaManual: json['direccionRecogidaManual'],
      direccionLlegadaManual: json['direccionLlegadaManual'],
      fechaViaje: json['fechaViaje'],
      horaViaje: json['horaViaje'],

      nochesAlojamiento: json['nochesAlojamiento'],
    );
  }
}

class Punto {
  final int id;
  final String nombre;

  Punto({required this.id, required this.nombre});

  factory Punto.fromJson(Map<String, dynamic> json) {
    return Punto(id: json['id'], nombre: json['nombre'] ?? 'Punto sin nombre');
  }
}

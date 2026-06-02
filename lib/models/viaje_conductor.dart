class ViajeConductor {
  final int viajeId;
  final String estado;
  final String placaVehiculo;
  final String? nombreConductor;
  final int? cantidadPasajeros;
  final String? puntoInicioReal;
  final String? puntoFinReal;
  final DateTime? horaInicioReal;
  final DateTime? horaFinReal;

  // Aquí guardaremos la lista que llega del backend
  final List<String> paradas;

  ViajeConductor({
    required this.viajeId,
    required this.estado,
    required this.placaVehiculo,
    this.nombreConductor,
    this.cantidadPasajeros,
    this.puntoInicioReal,
    this.puntoFinReal,
    this.horaInicioReal,
    this.horaFinReal,
    this.paradas = const [],
  });

  factory ViajeConductor.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(String? dateString) {
      if (dateString == null) return null;
      try {
        return DateTime.parse(dateString);
      } catch (e) {
        return null;
      }
    }

    // --- LÓGICA DE EXTRACCIÓN REAL ---
    List<String> extraerRuta() {
      // 1. Buscamos el campo exacto que agregamos en el Backend: 'puntosVisitados'
      var datosBackend = json['puntosVisitados'];

      // 2. Validación de seguridad: Si viene null, devolvemos lista vacía
      if (datosBackend == null || datosBackend is! List) {
        return [];
      }

      // 3. Convertimos a lista de Strings limpia
      return datosBackend.map((e) => e.toString()).toList();
    }

    return ViajeConductor(
      viajeId: json['viajeId'] ?? 0,
      estado: json['estado'] ?? 'DESCONOCIDO',
      placaVehiculo: json['placaVehiculo'] ?? 'N/A',
      nombreConductor: json['nombreConductor'],
      cantidadPasajeros: json['cantidadPasajeros'],
      puntoInicioReal: json['puntoInicioReal'],
      puntoFinReal: json['puntoFinReal'],
      horaInicioReal: parseDate(json['horaInicioReal']),
      horaFinReal: parseDate(json['horaFinReal']),
      paradas: extraerRuta(), // <--- AQUÍ SE LLENA LA LISTA
    );
  }

  String get duracionFormateada {
    if (horaInicioReal == null || horaFinReal == null) return 'N/A';
    final Duration duracion = horaFinReal!.difference(horaInicioReal!);
    if (duracion.isNegative) return 'N/A';
    final horas = duracion.inHours;
    final minutos = duracion.inMinutes.remainder(60);
    String result = '';
    if (horas > 0) result += '$horas h ';
    result += '$minutos min';
    return result.trim().isEmpty ? '< 1 min' : result;
  }
}

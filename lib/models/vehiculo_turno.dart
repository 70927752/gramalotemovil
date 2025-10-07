class VehiculoTurno {
  final String placa;
  final int? turno;
  final String conductor;

  VehiculoTurno({required this.placa, this.turno, required this.conductor});

  factory VehiculoTurno.fromJson(Map<String, dynamic> json) {
    return VehiculoTurno(
      placa: json['placa'] ?? 'N/A',
      turno: json['turno'],
      conductor: json['conductor'] ?? 'Sin asignar',
    );
  }
}

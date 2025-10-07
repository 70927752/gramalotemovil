class ViajeConductor {
  final int viajeId;
  final String estado;
  final String placaVehiculo;

  ViajeConductor({
    required this.viajeId,
    required this.estado,
    required this.placaVehiculo,
  });

  factory ViajeConductor.fromJson(Map<String, dynamic> json) {
    return ViajeConductor(
      viajeId: json['viajeId'],
      estado: json['estado'],
      placaVehiculo: json['placaVehiculo'],
    );
  }
}

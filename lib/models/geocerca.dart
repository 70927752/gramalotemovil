class Geocerca {
  final int id;
  final String? nombre;

  Geocerca({required this.id, required this.nombre});

  // Factory constructor para crear una Geocerca desde un JSON
  factory Geocerca.fromJson(Map<String, dynamic> json) {
    return Geocerca(id: json['id'], nombre: json['nombre']);
  }
}

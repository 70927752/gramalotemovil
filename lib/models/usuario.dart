class Usuario {
  final int id;
  final String? nombreCompleto;
  final String? rol; // Necesario para el filtro

  Usuario({required this.id, required this.nombreCompleto, required this.rol});

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'],
      nombreCompleto: json['nombreCompleto'],
      rol: json['rol'],
    );
  }
}

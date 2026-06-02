class Usuario {
  final int id;
  final String? nombreCompleto;
  final String? rol;
  final String? areaNombre;

  Usuario({
    required this.id,
    required this.nombreCompleto,
    required this.rol,
    this.areaNombre,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'],
      nombreCompleto: json['nombreCompleto'],
      rol: json['tipoUsuario'],
      areaNombre: json['nombreArea'],
    );
  }
}

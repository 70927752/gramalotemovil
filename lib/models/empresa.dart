class Empresa {
  final int id;
  final String nombre;

  Empresa({required this.id, required this.nombre});

  factory Empresa.fromJson(Map<String, dynamic> json) {
    return Empresa(
      id: json['id'],
      // Asumo que el campo se llama 'nombre' o 'nombreEmpresa', ajústalo si es necesario
      nombre: json['nombre'] ?? json['nombreEmpresa'],
    );
  }
}

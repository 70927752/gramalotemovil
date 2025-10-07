class Snack {
  final int id;
  final String descripcion;

  Snack({required this.id, required this.descripcion});

  factory Snack.fromJson(Map<String, dynamic> json) {
    return Snack(id: json['id'], descripcion: json['descripcion']);
  }
}

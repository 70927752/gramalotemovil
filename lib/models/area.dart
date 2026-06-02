class Area {
  final int id;
  final String nombreArea;

  Area({required this.id, required this.nombreArea});

  factory Area.fromJson(Map<String, dynamic> json) {
    return Area(id: json['id'], nombreArea: json['nombreArea']);
  }
}

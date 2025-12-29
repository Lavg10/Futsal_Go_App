class Ground {
  final int id;
  final int futsalId;
  final String groundName;
  final String type;
  final int price;
  final List<String> images;

  Ground({
    required this.id,
    required this.futsalId,
    required this.groundName,
    required this.type,
    required this.price,
    required this.images,
  });

  factory Ground.fromJson(Map<String, dynamic> json) {
    List<String> imgs = [];
    if (json['images'] != null) {
      imgs = List<String>.from(json['images']);
    }
    return Ground(
      id: json['id'],
      futsalId: json['futsal_id'],
      groundName: json['ground_name'],
      type: json['type'],
      price: json['price'],
      images: imgs,
    );
  }
}

class Futsal {
  final int id;
  final String futsalName;
  final String? locationName;
  final double? lat;
  final double? lng;

  Futsal({
    required this.id,
    required this.futsalName,
    this.locationName,
    this.lat,
    this.lng,
  });

  factory Futsal.fromJson(Map<String, dynamic> json) {
    return Futsal(
      id: json['id'],
      futsalName: json['futsal_name'],
      locationName: json['location_name'],
      lat: (json['lat'] != null)
          ? double.tryParse(json['lat'].toString())
          : null,
      lng: (json['lng'] != null)
          ? double.tryParse(json['lng'].toString())
          : null,
    );
  }
}

class Booking {
  final int id;
  final int futsalId;
  final int groundId;
  final int userId;
  final String date;
  final String? timeSlot;
  final List<String>? timeSlots;
  final String? purpose;
  final String? entryFee;
  final String status;

  Booking({
    required this.id,
    required this.futsalId,
    required this.groundId,
    required this.userId,
    required this.date,
    this.timeSlot,
    this.timeSlots,
    this.purpose,
    this.entryFee,
    required this.status,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    List<String>? multiSlots;
    if (json['time_slots'] != null) {
      multiSlots = List<String>.from(json['time_slots']);
    }

    return Booking(
      id: json['id'],
      futsalId: json['futsal_id'],
      groundId: json['ground_id'],
      userId: json['user_id'],
      date: json['date'],
      timeSlot: json['time_slot'],
      timeSlots: multiSlots,
      purpose: json['purpose'],
      entryFee: json['entry_fee'],
      status: json['status'],
    );
  }
}

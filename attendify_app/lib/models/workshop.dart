
class Workshop {
  final int id;
  final String title;
  final String description;
  final String venue;
  final String workshopDate;
  final String workshopTime;
  final String workshopEndTime;
  final int capacity;
  final int enrolledCount;
  final String status;
  final bool isEnrolled;

  Workshop({
    required this.id,
    required this.title,
    required this.description,
    required this.venue,
    required this.workshopDate,
    this.workshopTime = '',
    this.workshopEndTime = '',
    required this.capacity,
    required this.enrolledCount,
    required this.status,
    this.isEnrolled = false,
  });

  factory Workshop.fromJson(Map<String, dynamic> json) {
    final enrolledValue = json['is_enrolled'];

    return Workshop(
      id: int.parse(json['id'].toString()),
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      venue: json['venue'] ?? '',
      workshopDate: json['workshop_date'] ?? '',
      workshopTime: json['workshop_time'] ?? '',
      workshopEndTime: json['workshop_end_time'] ?? '',
      capacity: int.parse(json['capacity'].toString()),
      enrolledCount: int.parse(
        (json['enrolled_count'] ?? 0).toString(),
      ),
      status: json['status'] ?? 'active',
      isEnrolled: enrolledValue == true ||
          enrolledValue.toString() == '1',
    );
  }

  bool get hasAvailableSeats => enrolledCount < capacity;
}

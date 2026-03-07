import 'package:cloud_firestore/cloud_firestore.dart';

class Attendance {
  final String sessionId;
  final List<String> presentPlayerIds;
  final DateTime date;

  Attendance({
    required this.sessionId,
    required this.presentPlayerIds,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'presentPlayerIds': presentPlayerIds,
      'date': date,
    };
  }

  factory Attendance.fromMap(Map<String, dynamic> map, String id) {
    return Attendance(
      sessionId: id,
      presentPlayerIds: List<String>.from(map['presentPlayerIds'] ?? []),
      date: (map['date'] as Timestamp).toDate(),
    );
  }
}

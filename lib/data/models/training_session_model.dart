import 'package:cloud_firestore/cloud_firestore.dart';

class TrainingSession {
  final String id;
  final String title;
  final String type; // e.g., "Tactique", "Physique", "Technique"
  final DateTime date;
  final List<String> presentPlayerIds;
  final String? notes;

  TrainingSession({
    required this.id,
    required this.title,
    required this.type,
    required this.date,
    required this.presentPlayerIds,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'type': type,
      'date': Timestamp.fromDate(date),
      'presentPlayerIds': presentPlayerIds,
      'notes': notes,
    };
  }

  factory TrainingSession.fromMap(Map<String, dynamic> map, String id) {
    return TrainingSession(
      id: id,
      title: map['title'] ?? 'Séance sans titre',
      type: map['type'] ?? 'Général',
      date: (map['date'] as Timestamp).toDate(),
      presentPlayerIds: List<String>.from(map['presentPlayerIds'] ?? []),
      notes: map['notes'],
    );
  }
}

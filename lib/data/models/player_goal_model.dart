import 'package:cloud_firestore/cloud_firestore.dart';

class PlayerGoal {
  final String id;
  final String playerId;
  final String description;
  final DateTime createdAt;
  final DateTime targetDate;
  final bool isCompleted;
  final int progress; // 0 to 100

  const PlayerGoal({
    required this.id,
    required this.playerId,
    required this.description,
    required this.createdAt,
    required this.targetDate,
    this.isCompleted = false,
    this.progress = 0,
  });

  factory PlayerGoal.fromMap(Map<String, dynamic> data, String documentId) {
    return PlayerGoal(
      id: documentId,
      playerId: data['player_id'] ?? '',
      description: data['description'] ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      targetDate: (data['target_date'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 30)),
      isCompleted: data['is_completed'] ?? false,
      progress: (data['progress'] as num?)?.toInt() ?? 0,
    );
  }

  factory PlayerGoal.fromFirestore(DocumentSnapshot doc) {
    return PlayerGoal.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'player_id': playerId,
      'description': description,
      'created_at': Timestamp.fromDate(createdAt),
      'target_date': Timestamp.fromDate(targetDate),
      'is_completed': isCompleted,
      'progress': progress,
    };
  }

  Map<String, dynamic> toFirestore() => toMap();

  PlayerGoal copyWith({
    String? id,
    String? playerId,
    String? description,
    DateTime? createdAt,
    DateTime? targetDate,
    bool? isCompleted,
    int? progress,
  }) {
    return PlayerGoal(
      id: id ?? this.id,
      playerId: playerId ?? this.playerId,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      targetDate: targetDate ?? this.targetDate,
      isCompleted: isCompleted ?? this.isCompleted,
      progress: progress ?? this.progress,
    );
  }
}

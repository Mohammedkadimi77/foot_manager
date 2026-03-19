import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Model : PlayerTrainingPerformance
// ─────────────────────────────────────────────────────────────────────────────

class PlayerTrainingPerformance {
  final String playerId;
  final bool isPresent;
  final int? physicalRating; // 1-10
  final int? technicalRating; // 1-10
  final int? mentalRating; // 1-10
  final String? notes;

  const PlayerTrainingPerformance({
    required this.playerId,
    this.isPresent = true,
    this.physicalRating,
    this.technicalRating,
    this.mentalRating,
    this.notes,
  });

  factory PlayerTrainingPerformance.fromMap(Map<String, dynamic> map) {
    return PlayerTrainingPerformance(
      playerId: map['player_id'] ?? '',
      isPresent: map['is_present'] ?? true,
      physicalRating: (map['physical_rating'] as num?)?.toInt(),
      technicalRating: (map['technical_rating'] as num?)?.toInt(),
      mentalRating: (map['mental_rating'] as num?)?.toInt(),
      notes: map['notes'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'player_id': playerId,
      'is_present': isPresent,
      if (physicalRating != null) 'physical_rating': physicalRating,
      if (technicalRating != null) 'technical_rating': technicalRating,
      if (mentalRating != null) 'mental_rating': mentalRating,
      if (notes != null) 'notes': notes,
    };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Model : ExerciseEntry
// ─────────────────────────────────────────────────────────────────────────────

class ExerciseEntry {
  final String name;
  final int durationMinutes;
  final String? description;

  const ExerciseEntry({
    required this.name,
    required this.durationMinutes,
    this.description,
  });

  factory ExerciseEntry.fromMap(Map<String, dynamic> map) => ExerciseEntry(
    name:            map['name']             ?? '',
    durationMinutes: (map['duration_minutes'] as num?)?.toInt() ?? 15,
    description:     map['description'],
  );

  Map<String, dynamic> toMap() => {
    'name':             name,
    'duration_minutes': durationMinutes,
    'description':      description,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Model : TrainingSession  (fusionné ancien + nouveau format Firestore)
// ─────────────────────────────────────────────────────────────────────────────

class TrainingSession {
  final String id;
  final DateTime date;

  /// Nouveau champ principal (Firestore: 'theme')
  final String theme;

  /// Alias rétrocompatible pour l'ancien champ 'title'
  String get title => theme;

  /// Type de séance (Technique, Tactique, Physique…)
  final String type;

  /// Durée totale en minutes
  final int durationMinutes;

  /// Liste des exercices structurés
  final List<ExerciseEntry> exercises;

  /// Liste des performances détaillées par joueur
  final List<PlayerTrainingPerformance> performances;

  /// IDs des joueurs présents (rétrocompatible, dérivé des performances)
  List<String> get attendance => performances.where((p) => p.isPresent).map((p) => p.playerId).toList();

  /// Alias rétrocompatible pour 'attendance'
  List<String> get presentPlayerIds => attendance;

  /// Notes libres
  final String notes;

  const TrainingSession({
    required this.id,
    required this.date,
    required this.theme,
    this.type = 'Technique',
    this.durationMinutes = 90,
    this.exercises = const [],
    this.performances = const [],
    this.notes = '',
  });

  // ── fromFirestore (nouveau format) ──────────────────────────────────────────

  factory TrainingSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final ts = data['date'] as Timestamp?;

    return TrainingSession(
      id:              doc.id,
      date:            ts?.toDate() ?? DateTime.now(),
      theme:           data['theme'] ?? data['title'] ?? '',
      type:            data['type']  ?? 'Technique',
      durationMinutes: (data['duration_minutes'] as num?)?.toInt() ?? 90,
      exercises:       ((data['exercises'] as List<dynamic>?) ?? [])
                         .map((e) => ExerciseEntry.fromMap(e as Map<String, dynamic>))
                         .toList(),
      performances:    (data['performances'] as List<dynamic>?)
                           ?.map((p) => PlayerTrainingPerformance.fromMap(p as Map<String, dynamic>))
                           .toList() ??
                       // Fallback to legacy attendance list if performances are missing
                       List<String>.from(data['attendance'] ?? data['presentPlayerIds'] ?? [])
                           .map((id) => PlayerTrainingPerformance(playerId: id, isPresent: true))
                           .toList(),
      notes:           data['notes'] ?? '',
    );
  }

  /// Alias pour les anciens fromMap
  factory TrainingSession.fromMap(Map<String, dynamic> data, String id) {
    final ts = data['date'];
    final date = ts is Timestamp
        ? ts.toDate()
        : ts is DateTime
            ? ts
            : DateTime.now();

    return TrainingSession(
      id:         id,
      date:       date,
      theme:      data['theme'] ?? data['title'] ?? '',
      type:       data['type']  ?? 'Technique',
      durationMinutes: (data['duration_minutes'] as num?)?.toInt() ?? 90,
      exercises:  ((data['exercises'] as List<dynamic>?) ?? [])
                    .map((e) => ExerciseEntry.fromMap(e as Map<String, dynamic>))
                    .toList(),
      performances: (data['performances'] as List<dynamic>?)
                      ?.map((p) => PlayerTrainingPerformance.fromMap(p as Map<String, dynamic>))
                      .toList() ??
                    List<String>.from(data['attendance'] ?? data['presentPlayerIds'] ?? [])
                      .map((id) => PlayerTrainingPerformance(playerId: id, isPresent: true))
                      .toList(),
      notes:      data['notes'] ?? '',
    );
  }

  // ── toFirestore (nouveau format → Firestore) ────────────────────────────────

  Map<String, dynamic> toFirestore() => {
    'theme':            theme,
    'type':             type,
    'date':             Timestamp.fromDate(date),
    'duration_minutes': durationMinutes,
    'exercises':        exercises.map((e) => e.toMap()).toList(),
    'performances':     performances.map((p) => p.toMap()).toList(),
    'attendance':       attendance, // For backward compatibility in Firestore querying
    'notes':            notes,
  };

  /// Alias rétrocompatible
  Map<String, dynamic> toMap() => toFirestore();
}

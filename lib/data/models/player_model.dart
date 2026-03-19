import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Enums
// ─────────────────────────────────────────────────────────────────────────────

enum PlayerStatus { active, injured, suspended, inactive }

extension PlayerStatusX on PlayerStatus {
  String get label {
    switch (this) {
      case PlayerStatus.active:    return 'Actif';
      case PlayerStatus.injured:   return 'Blessé';
      case PlayerStatus.suspended: return 'Suspendu';
      case PlayerStatus.inactive:  return 'Inactif';
    }
  }

  static PlayerStatus fromString(String s) {
    return PlayerStatus.values.firstWhere(
      (e) => e.name == s,
      orElse: () => PlayerStatus.active,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Model : StatsSummary
// ─────────────────────────────────────────────────────────────────────────────

class StatsSummary {
  final int goals;
  final int assists;
  final int matchesPlayed;

  const StatsSummary({
    this.goals = 0,
    this.assists = 0,
    this.matchesPlayed = 0,
  });

  factory StatsSummary.fromMap(Map<String, dynamic> map) {
    return StatsSummary(
      goals:         (map['goals']         as num?)?.toInt() ?? 0,
      assists:       (map['assists']       as num?)?.toInt() ?? 0,
      matchesPlayed: (map['matches_played'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'goals':          goals,
    'assists':        assists,
    'matches_played': matchesPlayed,
  };

  StatsSummary copyWith({int? goals, int? assists, int? matchesPlayed}) {
    return StatsSummary(
      goals:         goals         ?? this.goals,
      assists:       assists       ?? this.assists,
      matchesPlayed: matchesPlayed ?? this.matchesPlayed,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Model : Player
// ─────────────────────────────────────────────────────────────────────────────

class Player {
  final String id;
  final String name;
  final String? photoUrl;
  final String preferredPosition;
  final PlayerStatus status;
  final int number;
  final StatsSummary statsSummary;

  // ── Champs locaux conservés pour compatibilité ───────────────────────────
  final int age;
  final String strongFoot;
  final int endurance;
  final double rating;
  // Alias pour accès rapide depuis le code existant
  String get position => preferredPosition;

  const Player({
    required this.id,
    required this.name,
    this.photoUrl,
    required this.preferredPosition,
    this.status = PlayerStatus.active,
    this.number = 0,
    this.statsSummary = const StatsSummary(),
    this.age = 20,
    this.strongFoot = 'Droit',
    this.endurance = 70,
    this.rating = 5.0,
  });

  // ── Firestore ─────────────────────────────────────────────────────────────

  factory Player.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Player(
      id:                doc.id,
      name:              data['name']               ?? '',
      photoUrl:          data['photo_url'],
      preferredPosition: data['preferred_position'] ?? 'MC',
      status:            PlayerStatusX.fromString(data['status'] ?? 'active'),
      number:            (data['number'] as num?)?.toInt() ?? 0,
      statsSummary:      StatsSummary.fromMap(
                           (data['stats_summary'] as Map<String, dynamic>?) ?? {},
                         ),
      age:               (data['age']       as num?)?.toInt()    ?? 20,
      strongFoot:        data['strong_foot'] ?? 'Droit',
      endurance:         (data['endurance'] as num?)?.toInt()    ?? 70,
      rating:            (data['rating']    as num?)?.toDouble() ?? 5.0,
    );
  }

  /// Compatibilité avec l'ancien fromMap
  factory Player.fromMap(Map<String, dynamic> data, String id) {
    return Player(
      id:                id,
      name:              data['name']               ?? '',
      photoUrl:          data['photoUrl'] ?? data['photo_url'],
      preferredPosition: data['preferred_position'] ?? data['position'] ?? 'MC',
      status:            PlayerStatusX.fromString(data['status'] ?? 'active'),
      number:            (data['number'] as num?)?.toInt() ?? 0,
      statsSummary:      StatsSummary.fromMap(
                           (data['stats_summary'] as Map<String, dynamic>?) ?? {},
                         ),
      age:               (data['age']       as num?)?.toInt()    ?? 20,
      strongFoot:        data['strongFoot'] ?? data['strong_foot'] ?? 'Droit',
      endurance:         (data['endurance'] as num?)?.toInt()    ?? 70,
      rating:            (data['rating']    as num?)?.toDouble() ?? 5.0,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name':               name,
    'photo_url':          photoUrl,
    'preferred_position': preferredPosition,
    'status':             status.name,
    'number':             number,
    'stats_summary':      statsSummary.toMap(),
    'age':                age,
    'strong_foot':        strongFoot,
    'endurance':          endurance,
    'rating':             rating,
  };

  Map<String, dynamic> toMap() => toFirestore()
    ..['photoUrl']  = photoUrl
    ..['position']  = preferredPosition;
}
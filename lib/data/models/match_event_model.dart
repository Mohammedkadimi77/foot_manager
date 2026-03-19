import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Enum : EventType
// ─────────────────────────────────────────────────────────────────────────────

enum EventType {
  but,
  passeDecisive,
  cartonJaune,
  cartonRouge,
  remplacement,
  penaltyMarque,
  penaltyRate,
}

extension EventTypeX on EventType {
  String get label {
    switch (this) {
      case EventType.but:             return 'But';
      case EventType.passeDecisive:   return 'Passe D.';
      case EventType.cartonJaune:     return 'Carton Jaune';
      case EventType.cartonRouge:     return 'Carton Rouge';
      case EventType.remplacement:    return 'Remplacement';
      case EventType.penaltyMarque:   return 'Pénalty Marqué';
      case EventType.penaltyRate:     return 'Pénalty Raté';
    }
  }

  String get emoji {
    switch (this) {
      case EventType.but:           return '⚽';
      case EventType.passeDecisive: return '🎯';
      case EventType.cartonJaune:   return '🟨';
      case EventType.cartonRouge:   return '🟥';
      case EventType.remplacement:  return '🔄';
      case EventType.penaltyMarque: return '✅';
      case EventType.penaltyRate:   return '❌';
    }
  }

  static EventType fromString(String s) {
    return EventType.values.firstWhere(
      (e) => e.name == s,
      orElse: () => EventType.but,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Model : MatchEvent  (sub-collection de Matches)
// ─────────────────────────────────────────────────────────────────────────────

class MatchEvent {
  final String id;
  final String matchId;
  final String playerId;
  final EventType type;
  final int minute;

  const MatchEvent({
    required this.id,
    required this.matchId,
    required this.playerId,
    required this.type,
    required this.minute,
  });

  /// Depuis la sub-collection : matches/{matchId}/events/{eventId}
  factory MatchEvent.fromFirestore(DocumentSnapshot doc, String matchId) {
    final data = doc.data() as Map<String, dynamic>;
    return MatchEvent(
      id:       doc.id,
      matchId:  matchId,
      playerId: data['player_id'] ?? '',
      type:     EventTypeX.fromString(data['type'] ?? 'but'),
      minute:   (data['minute'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'match_id':  matchId,
    'player_id': playerId,
    'type':      type.name,
    'minute':    minute,
  };
}

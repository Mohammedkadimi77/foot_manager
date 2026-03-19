import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Model : LineupEntry  (un joueur dans la composition)
// ─────────────────────────────────────────────────────────────────────────────

class LineupEntry {
  final String playerId;
  final String positionName;
  /// Position relative sur le terrain : valeurs entre 0.0 et 1.0
  final double coordinateX;
  final double coordinateY;

  const LineupEntry({
    required this.playerId,
    required this.positionName,
    required this.coordinateX,
    required this.coordinateY,
  });

  factory LineupEntry.fromMap(Map<String, dynamic> map) {
    return LineupEntry(
      playerId:     map['player_id']    ?? '',
      positionName: map['position_name'] ?? '',
      coordinateX:  (map['coordinate_x'] as num?)?.toDouble() ?? 0.5,
      coordinateY:  (map['coordinate_y'] as num?)?.toDouble() ?? 0.5,
    );
  }

  Map<String, dynamic> toMap() => {
    'player_id':     playerId,
    'position_name': positionName,
    'coordinate_x':  coordinateX,
    'coordinate_y':  coordinateY,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Model : MatchScore
// ─────────────────────────────────────────────────────────────────────────────

class MatchScore {
  final int team;
  final int opponent;

  const MatchScore({this.team = 0, this.opponent = 0});

  factory MatchScore.fromMap(Map<String, dynamic> map) {
    return MatchScore(
      team:     (map['team']     as num?)?.toInt() ?? 0,
      opponent: (map['opponent'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {'team': team, 'opponent': opponent};
}

// ─────────────────────────────────────────────────────────────────────────────
// Model : Match
// ─────────────────────────────────────────────────────────────────────────────

class MatchModel {
  final String id;
  final String opponentName;
  final DateTime date;
  final String location;
  final String formation;
  final MatchScore score;
  final List<LineupEntry> lineup;

  const MatchModel({
    required this.id,
    required this.opponentName,
    required this.date,
    required this.location,
    required this.formation,
    required this.score,
    required this.lineup,
  });

  factory MatchModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final ts = data['date'] as Timestamp?;

    return MatchModel(
      id:           doc.id,
      opponentName: data['opponent_name'] ?? '',
      date:         ts?.toDate() ?? DateTime.now(),
      location:     data['location']  ?? '',
      formation:    data['formation'] ?? '4-3-3',
      score:        MatchScore.fromMap(
                      (data['score'] as Map<String, dynamic>?) ?? {},
                    ),
      lineup:       ((data['lineup'] as List<dynamic>?) ?? [])
                      .map((e) => LineupEntry.fromMap(e as Map<String, dynamic>))
                      .toList(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'opponent_name': opponentName,
    'date':          Timestamp.fromDate(date),
    'location':      location,
    'formation':     formation,
    'score':         score.toMap(),
    'lineup':        lineup.map((e) => e.toMap()).toList(),
  };
}

import 'package:cloud_firestore/cloud_firestore.dart';

enum MatchEventType { goal, substitution, card, Other }

class MatchEvent {
  final String id;
  final String playerId;
  final String playerName;
  final String type; // 'goal', 'sub', etc.
  final Duration elapsed;
  final DateTime timestamp;

  MatchEvent({
    required this.id,
    required this.playerId,
    required this.playerName,
    required this.type,
    required this.elapsed,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'playerId': playerId,
      'playerName': playerName,
      'type': type,
      'elapsedSeconds': elapsed.inSeconds,
      'timestamp': timestamp,
    };
  }

  factory MatchEvent.fromMap(Map<String, dynamic> map, String id) {
    return MatchEvent(
      id: id,
      playerId: map['playerId'] ?? '',
      playerName: map['playerName'] ?? '',
      type: map['type'] ?? 'goal',
      elapsed: Duration(seconds: map['elapsedSeconds'] ?? 0),
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }
}

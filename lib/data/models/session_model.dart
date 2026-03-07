enum SessionType { match, training }

class Session {
  final String id;
  final DateTime date;
  final SessionType type;
  final String formation; // ex: "4-4-2" ou "3-5-2"
  final Map<String, dynamic> playerPositions; // Stocke l'ID du joueur et ses coordonnées {x, y}

  Session({
    required this.id,
    required this.date,
    required this.type,
    required this.formation,
    required this.playerPositions,
  });

  factory Session.fromMap(Map<String, dynamic> data, String id) {
    return Session(
      id: id,
      date: (data['date'] as dynamic).toDate(),
      type: data['type'] == 'match' ? SessionType.match : SessionType.training,
      formation: data['formation'] ?? 'Libre',
      playerPositions: data['playerPositions'] ?? {},
    );
  }
}
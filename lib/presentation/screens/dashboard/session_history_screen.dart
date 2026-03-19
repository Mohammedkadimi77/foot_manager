import 'package:flutter/material.dart';
import '../../../data/models/player_model.dart';
import '../../../data/models/match_model.dart';
import '../../../data/services/database_service.dart';
import '../tactical/tactical_screen.dart';
import 'package:intl/intl.dart';

class SessionHistoryScreen extends StatelessWidget {
  final List<Player> teamPlayers;
  final _db = DatabaseService();

  SessionHistoryScreen({super.key, required this.teamPlayers});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Historique des Matchs")),
      body: StreamBuilder<List<MatchModel>>(
        stream: _db.getMatchesStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Erreur de chargement"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final matches = snapshot.data!;

          if (matches.isEmpty) {
            return const Center(child: Text("Aucun match enregistré"));
          }

          return ListView.builder(
            itemCount: matches.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final match = matches[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.blueAccent,
                    child: Icon(Icons.emoji_events, color: Colors.white),
                  ),
                  title: Text(
                    "Contre : ${match.opponentName}",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "Le ${DateFormat('dd/MM/yyyy • HH:mm').format(match.date)} - Formation ${match.formation}",
                  ),
                  trailing: Text(
                    "${match.score.team} - ${match.score.opponent}",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  onTap: () {
                    // Reconvertir la lineup en Map de positions pour le TacticalScreen
                    final Map<String, Offset> loadedPositions = {};
                    for (var entry in match.lineup) {
                      loadedPositions[entry.playerId] = Offset(entry.coordinateX, entry.coordinateY);
                    }

                    Navigator.push(context, MaterialPageRoute(
                      builder: (context) => TacticalScreen(
                        teamPlayers: teamPlayers,
                        initialPositions: loadedPositions,
                      )
                    ));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
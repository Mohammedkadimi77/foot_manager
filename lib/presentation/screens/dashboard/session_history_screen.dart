import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../tactical/tactical_screen.dart';
import '../../../data/models/player_model.dart';

class SessionHistoryScreen extends StatelessWidget {
  final List<Player> teamPlayers;

  const SessionHistoryScreen({super.key, required this.teamPlayers});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Historique des Tactiques")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('sessions')
            .orderBy('date', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Erreur de chargement"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final sessions = snapshot.data!.docs;

          return ListView.builder(
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              var session = sessions[index].data() as Map<String, dynamic>;
              return ListTile(
                leading: Icon(session['type'] == 'Match' ? Icons.emoji_events : Icons.fitness_center),
                title: Text(session['title'] ?? "Sans titre"),
                subtitle: Text("Enregistré le : ${(session['date'] as Timestamp).toDate().toString().substring(0, 10)}"),
                onTap: () {
                  Map<String, dynamic> savedPos = session['positions'] ?? {};
                  
                  Map<String, Offset> loadedPositions = {};
                  savedPos.forEach((playerId, coords) {
                    loadedPositions[playerId] = Offset(coords['x'], coords['y']);
                  });

                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) => TacticalScreen(
                      teamPlayers: teamPlayers,
                      initialPositions: loadedPositions,
                    )
                  ));
                },
              );
            },
          );
        },
      ),
    );
  }
}
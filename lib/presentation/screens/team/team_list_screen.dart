import 'package:flutter/material.dart';
import '../../../data/services/database_service.dart';
import '../../../data/models/player_model.dart';
import 'add_player_screen.dart';
import '../tactical/tactical_screen.dart';
import '../dashboard/session_history_screen.dart';
import '../training/training_list_screen.dart';
import 'player_detail_screen.dart';
import '../../../data/services/auth_service.dart';
import '../../../core/constants/colors.dart';

class TeamListScreen extends StatelessWidget {
  final DatabaseService _db = DatabaseService();

  TeamListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Player>>(
      stream: _db.getPlayersStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(body: Center(child: Text("Erreur de chargement")));
        }
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final players = snapshot.data!;
        return Scaffold(
          appBar: AppBar(
            title: const Text("Foot Manager"),
            actions: [
              IconButton(
                icon: const Icon(Icons.sports_soccer),
                tooltip: "Tableau Tactique",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TacticalScreen(teamPlayers: players),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.history),
                tooltip: "Historique Tactique",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SessionHistoryScreen(teamPlayers: players),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.assignment_turned_in),
                tooltip: "Suivi Entraînements",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TrainingListScreen(teamPlayers: players),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await AuthService().signOut();
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.accent,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (c) => const AddPlayerScreen()),
            ),
            child: const Icon(Icons.add, color: Colors.white),
          ),
          body: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: players.length,
            itemBuilder: (context, index) {
              final player = players[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        player.position,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    player.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(Icons.star, size: 16, color: Colors.amber[700]),
                        const SizedBox(width: 4),
                        Text(
                          player.rating.toStringAsFixed(1),
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber[900]),
                        ),
                        const SizedBox(width: 12),
                        Text("Pied: ${player.strongFoot}", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      ],
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                  onTap: () => Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (c) => PlayerDetailScreen(player: player))
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../data/models/training_session_model.dart';
import '../../../data/models/player_model.dart';
import '../../../data/services/database_service.dart';
import '../../../core/constants/colors.dart';
import '../../widgets/premium_button.dart';
import 'add_training_screen.dart';
import 'training_detail_screen.dart';

class TrainingListScreen extends StatelessWidget {
  final List<Player> teamPlayers;
  TrainingListScreen({super.key, required this.teamPlayers});

  final _db = DatabaseService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Entraînements")),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accent,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (c) => AddTrainingScreen(teamPlayers: teamPlayers))
        ),
        label: const Text("Nouvelle Séance", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<List<TrainingSession>>(
        stream: _db.getTrainingsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sports_soccer, size: 80, color: AppColors.primary.withOpacity(0.1)),
                  const SizedBox(height: 16),
                  const Text("Aucun entraînement enregistré", style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  PremiumButton(
                    text: "Commencer une séance",
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (c) => AddTrainingScreen(teamPlayers: teamPlayers))
                    ),
                  ),
                ],
              ),
            );
          }

          final sessions = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];
              final attendanceRate = (session.presentPlayerIds.length / teamPlayers.length * 100).toStringAsFixed(0);
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: _getTypeIcon(session.type),
                  title: Text(session.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      "${DateFormat('dd/MM/yyyy • HH:mm').format(session.date)}",
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getRateColor(double.parse(attendanceRate)).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      "$attendanceRate%",
                      style: TextStyle(
                        color: _getRateColor(double.parse(attendanceRate)),
                        fontWeight: FontWeight.bold,
                        fontSize: 14
                      ),
                    ),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (c) => TrainingDetailScreen(session: session, teamPlayers: teamPlayers))
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _getTypeIcon(String type) {
    IconData icon;
    Color color;
    switch (type) {
      case "Technique":
        icon = Icons.star_rounded;
        color = Colors.blue;
        break;
      case "Tactique":
        icon = Icons.grid_view_rounded;
        color = Colors.orange;
        break;
      case "Physique":
        icon = Icons.fitness_center_rounded;
        color = Colors.red;
        break;
      default:
        icon = Icons.sports_soccer_rounded;
        color = AppColors.accent;
    }
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  Color _getRateColor(double rate) {
    if (rate >= 80) return AppColors.accent;
    if (rate >= 50) return Colors.orange;
    return Colors.red;
  }
}

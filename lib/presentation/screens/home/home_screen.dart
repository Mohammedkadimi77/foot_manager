import 'package:flutter/material.dart';
import '../team/team_list_screen.dart';
import '../tactical/tactical_screen.dart';
import '../dashboard/session_history_screen.dart';
import '../training/training_list_screen.dart';
import '../../../core/constants/colors.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/database_service.dart';
import '../../../data/models/player_model.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Foot Manager Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().signOut();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Bienvenue, Coach !",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.textHeader,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Gérez votre effectif et préparez vos matchs.",
              style: TextStyle(color: AppColors.textBody.withOpacity(0.7)),
            ),
            const SizedBox(height: 32),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: MediaQuery.of(context).size.width > 600 ? 2 : 1,
              mainAxisSpacing: 20,
              crossAxisSpacing: 20,
              childAspectRatio: 1.5,
              children: [
                _buildMenuCard(
                  context,
                  title: "Gestion d'Équipe",
                  subtitle: "Liste des joueurs et stats",
                  icon: Icons.people_rounded,
                  color: Colors.blue[700]!,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (c) => TeamListScreen()),
                  ),
                ),
                _buildMenuCard(
                  context,
                  title: "Tableau Tactique",
                  subtitle: "Schémas et remplacements",
                  icon: Icons.sports_soccer_rounded,
                  color: AppColors.accent,
                  onTap: () async {
                    final players = await DatabaseService().getPlayers();
                    if (context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (c) => TacticalScreen(teamPlayers: players),
                        ),
                      );
                    }
                  },
                ),
                _buildMenuCard(
                  context,
                  title: "Historique",
                  subtitle: "Séances sauvegardées",
                  icon: Icons.history_rounded,
                  color: Colors.orange[700]!,
                  onTap: () async {
                     final players = await DatabaseService().getPlayers();
                     if (context.mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (c) => SessionHistoryScreen(teamPlayers: players),
                          ),
                        );
                     }
                  },
                ),
                _buildMenuCard(
                  context,
                  title: "Entraînements",
                  subtitle: "Suivi des exercices",
                  icon: Icons.assignment_rounded,
                  color: Colors.purple[700]!,
                  onTap: () async {
                    final players = await DatabaseService().getPlayers();
                    if (context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (c) => TrainingListScreen(teamPlayers: players),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shadowColor: color.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withOpacity(0.05),
                color.withOpacity(0.02),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textHeader,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textBody.withOpacity(0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

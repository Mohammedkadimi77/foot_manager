import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../team/team_list_screen.dart';
import '../tactical/tactical_screen.dart';
import '../dashboard/session_history_screen.dart';
import '../profile/profile_screen.dart';
import '../training/training_list_screen.dart';
import '../../../core/constants/colors.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/database_service.dart';
import '../../../data/models/player_model.dart';
import '../../../data/models/training_session_model.dart';

class HomeScreen extends StatelessWidget {
  final List<Player> teamPlayers;
  const HomeScreen({super.key, required this.teamPlayers});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Foot Manager Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const ProfileScreen()),
              );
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
            
            _buildSectionHeader("Derniers Événements"),
            const SizedBox(height: 16),
            
            StreamBuilder<List<TrainingSession>>(
              stream: DatabaseService().getTrainingsStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const SizedBox.shrink();
                }
                final latestTraining = snapshot.data!.first;
                return _buildEventCard(
                  context,
                  title: latestTraining.title,
                  subtitle: "Entraînement - ${DateFormat('dd/MM HH:mm').format(latestTraining.date)}",
                  icon: Icons.fitness_center_rounded,
                  color: Colors.purple[700]!,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (c) => TrainingListScreen(teamPlayers: teamPlayers))
                  ),
                );
              },
            ),
            
            const SizedBox(height: 12),
            
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('sessions')
                  .orderBy('date', descending: true)
                  .limit(1)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const SizedBox.shrink();
                }
                final sessionDoc = snapshot.data!.docs.first;
                final session = sessionDoc.data() as Map<String, dynamic>;
                return _buildEventCard(
                  context,
                  title: session['title'] ?? "Tactique sans titre",
                  subtitle: "Tactique - ${(session['date'] as Timestamp).toDate().toString().substring(0, 10)}",
                  icon: Icons.sports_soccer_rounded,
                  color: AppColors.accent,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (c) => SessionHistoryScreen(teamPlayers: teamPlayers))
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.textHeader,
      ),
    );
  }

  Widget _buildEventCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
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

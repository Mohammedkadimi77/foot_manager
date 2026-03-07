import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../data/models/training_session_model.dart';
import '../../../data/models/player_model.dart';
import '../../../data/services/database_service.dart';
import '../../../core/constants/colors.dart';
import '../../widgets/premium_button.dart';

class TrainingDetailScreen extends StatelessWidget {
  final TrainingSession session;
  final List<Player> teamPlayers;

  const TrainingDetailScreen({
    super.key,
    required this.session,
    required this.teamPlayers,
  });

  @override
  Widget build(BuildContext context) {
    final presentPlayers = teamPlayers.where((p) => session.presentPlayerIds.contains(p.id)).toList();
    final absentPlayers = teamPlayers.where((p) => !session.presentPlayerIds.contains(p.id)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Détails de Séance"),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 32),
            _buildInfoCard(),
            const SizedBox(height: 32),
            _buildPresenceSection(presentPlayers, absentPlayers),
            if (session.notes != null && session.notes!.isNotEmpty) ...[
              const SizedBox(height: 32),
              const Text("Notes & Objectifs", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  session.notes!,
                  style: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.textBody),
                ),
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(session.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.primary)),
        const SizedBox(height: 8),
        Text(
          DateFormat('EEEE d MMMM yyyy • HH:mm').format(session.date),
          style: TextStyle(color: Colors.grey[600], fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.premiumGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem("Type", session.type, Icons.category_outlined),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildStatItem("Présence", "${(session.presentPlayerIds.length / teamPlayers.length * 100).toStringAsFixed(0)}%", Icons.people_outline),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.accent, size: 24),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildPresenceSection(List<Player> present, List<Player> absent) {
    return Column(
      children: [
        _buildPresenceTile("Présents", present, Colors.green),
        const SizedBox(height: 16),
        _buildPresenceTile("Absents", absent, Colors.red),
      ],
    );
  }

  Widget _buildPresenceTile(String title, List<Player> players, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ExpansionTile(
        shape: const RoundedRectangleBorder(side: BorderSide.none),
        leading: Icon(Icons.circle, color: color, size: 12),
        title: Text("$title (${players.length})", style: const TextStyle(fontWeight: FontWeight.bold)),
        children: [
          if (players.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text("Aucun joueur", style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: players.length,
              itemBuilder: (context, index) {
                final p = players[index];
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 12,
                    backgroundColor: color.withOpacity(0.1),
                    child: Text(p.position, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(p.name),
                );
              },
            ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer cette séance ?"),
        content: const Text("Toutes les données de présence associées seront perdues."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("ANNULER")),
          TextButton(
            onPressed: () async {
              await DatabaseService().deleteTrainingSession(session.id);
              if (context.mounted) {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Go back to list
              }
            },
            child: const Text("SUPPRIMER", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

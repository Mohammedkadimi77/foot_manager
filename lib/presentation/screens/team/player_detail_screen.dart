import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../data/models/player_model.dart';
import '../../../data/models/training_session_model.dart';
import '../../../data/models/player_goal_model.dart';
import '../../../data/services/database_service.dart';
import '../../../core/constants/colors.dart';

class PlayerDetailScreen extends StatefulWidget {
  final Player player;
  const PlayerDetailScreen({super.key, required this.player});

  @override
  State<PlayerDetailScreen> createState() => _PlayerDetailScreenState();
}

class _PlayerDetailScreenState extends State<PlayerDetailScreen> {
  final _db = DatabaseService();
  late TextEditingController _nameController;
  late int _age;
  late String _strongFoot;
  late int _endurance;
  late double _rating;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.player.name);
    _age = widget.player.age;
    _strongFoot = widget.player.strongFoot;
    _endurance = widget.player.endurance;
    _rating = widget.player.rating;
  }

  void _save() async {
    final updatedPlayer = Player(
      id: widget.player.id,
      name: _nameController.text,
      preferredPosition: widget.player.position,
      photoUrl: widget.player.photoUrl,
      age: _age,
      strongFoot: _strongFoot,
      endurance: _endurance,
      rating: _rating,
    );
    await _db.updatePlayer(updatedPlayer);
    if (mounted) Navigator.pop(context);
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer le joueur ?"),
        content: Text("Es-tu sûr de vouloir supprimer ${widget.player.name} ? Cette action est irréversible."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await _db.deletePlayer(widget.player.id);
              if (mounted) {
                Navigator.pop(context); // Ferme le dialogue
                Navigator.pop(context); // Revient à la liste
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Joueur supprimé")),
                );
              }
            },
            child: const Text("Supprimer", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.player.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: _confirmDelete,
          ),
          IconButton(icon: const Icon(Icons.check), onPressed: _save),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: "Nom"),
          ),
          const SizedBox(height: 16),
          ListTile(
            title: const Text("Âge"),
            trailing: DropdownButton<int>(
              value: _age,
              items: List.generate(40, (i) => i + 15).map((e) => DropdownMenuItem(value: e, child: Text(e.toString()))).toList(),
              onChanged: (v) => setState(() => _age = v!),
            ),
          ),
          ListTile(
            title: const Text("Pied Fort"),
            trailing: DropdownButton<String>(
              value: _strongFoot,
              items: ['Droit', 'Gaucher', 'Ambidextre'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _strongFoot = v!),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text("Endurance"),
          ),
          Slider(
            value: _endurance.toDouble(),
            min: 1, max: 100, divisions: 100,
            label: _endurance.toString(),
            onChanged: (v) => setState(() => _endurance = v.toInt()),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text("Note Moyenne"),
          ),
          Slider(
            value: _rating,
            min: 1, max: 10, divisions: 18,
            label: _rating.toString(),
            onChanged: (v) => setState(() => _rating = v),
          ),
          const SizedBox(height: 24),
          const Text("Statistiques d'Entraînement", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
          const SizedBox(height: 12),
          _buildAttendanceStats(),

          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Objectifs (1 Mois)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
              IconButton(
                icon: const Icon(Icons.add_circle, color: AppColors.accent),
                onPressed: _showAddGoalDialog,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildGoalsList(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildAttendanceStats() {
    return StreamBuilder<List<TrainingSession>>(
      stream: _db.getTrainingsStream(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final trainings = snapshot.data!;
        if (trainings.isEmpty) {
          return const Text("Aucun entraînement enregistré.");
        }

        int presentCount = 0;
        int totalCount = trainings.length;

        for (var t in trainings) {
          if (t.attendance.contains(widget.player.id)) {
            presentCount++;
          }
        }

        final percentage = (presentCount / totalCount * 100).toStringAsFixed(0);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text("$presentCount / $totalCount", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  const SizedBox(height: 4),
                  const Text("Présences", style: TextStyle(color: AppColors.textBody, fontSize: 12)),
                ],
              ),
              Container(width: 1, height: 40, color: Colors.grey[300]),
              Column(
                children: [
                  Text("$percentage%", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: int.parse(percentage) >= 70 ? Colors.green : Colors.red)),
                  const SizedBox(height: 4),
                  const Text("Taux d'assiduité", style: TextStyle(color: AppColors.textBody, fontSize: 12)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGoalsList() {
    return StreamBuilder<List<PlayerGoal>>(
      stream: _db.getPlayerGoalsStream(widget.player.id),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final goals = snapshot.data!;
        if (goals.isEmpty) {
          return const Text("Aucun objectif défini.", style: TextStyle(fontStyle: FontStyle.italic));
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: goals.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final goal = goals[index];
            final daysLeft = goal.targetDate.difference(DateTime.now()).inDays;
            
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: goal.isCompleted ? Colors.green : AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(goal.description, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                      Checkbox(
                        value: goal.isCompleted,
                        activeColor: Colors.green,
                        onChanged: (val) {
                          _db.updatePlayerGoal(goal.copyWith(
                            isCompleted: val, 
                            progress: val == true ? 100 : goal.progress
                          ));
                        },
                      ),
                    ],
                  ),
                  Text(
                    goal.isCompleted 
                        ? "Objectif atteint !" 
                        : "Échéance : ${DateFormat('dd/MM/yyyy').format(goal.targetDate)} ($daysLeft jours restants)",
                    style: TextStyle(fontSize: 12, color: goal.isCompleted ? Colors.green : (daysLeft < 7 ? Colors.red : Colors.grey[600])),
                  ),
                  const SizedBox(height: 8),
                  if (!goal.isCompleted)
                    Row(
                      children: [
                        const Text("Progrès", style: TextStyle(fontSize: 12)),
                        Expanded(
                          child: Slider(
                            value: goal.progress.toDouble(),
                            min: 0, max: 100, divisions: 10,
                            label: "${goal.progress}%",
                            activeColor: AppColors.accent,
                            onChanged: (v) {
                              _db.updatePlayerGoal(goal.copyWith(progress: v.toInt()));
                            },
                          ),
                        ),
                        Text("${goal.progress}%", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAddGoalDialog() {
    final TextEditingController descController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Nouvel Objectif"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Quel défi souhaitez-vous donner à ce joueur pour le mois à venir ?"),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: "Description (ex: Améliorer le pied gauche)", border: OutlineInputBorder()),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("ANNULER")),
          ElevatedButton(
            onPressed: () async {
              if (descController.text.isNotEmpty) {
                final newGoal = PlayerGoal(
                  id: '',
                  playerId: widget.player.id,
                  description: descController.text,
                  createdAt: DateTime.now(),
                  targetDate: DateTime.now().add(const Duration(days: 30)),
                );
                await _db.addPlayerGoal(newGoal);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text("AJOUTER", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

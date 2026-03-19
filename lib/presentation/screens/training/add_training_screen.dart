import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../data/models/player_model.dart';
import '../../../data/models/training_session_model.dart';
import '../../../data/services/database_service.dart';
import '../../../core/constants/colors.dart';
import '../../widgets/premium_button.dart';

class AddTrainingScreen extends StatefulWidget {
  final List<Player> teamPlayers;
  const AddTrainingScreen({super.key, required this.teamPlayers});

  @override
  State<AddTrainingScreen> createState() => _AddTrainingScreenState();
}

class _AddTrainingScreenState extends State<AddTrainingScreen> {
  final _db = DatabaseService();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedType = "Technique";
  final Map<String, PlayerTrainingPerformance> _performances = {};
  
  final List<String> _trainingTypes = ["Technique", "Tactique", "Physique", "Match Amical", "Autre"];

  @override
  void initState() {
    super.initState();
    for (var p in widget.teamPlayers) {
      _performances[p.id] = PlayerTrainingPerformance(playerId: p.id, isPresent: true);
    }
  }

  void _save() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez donner un titre à la séance")),
      );
      return;
    }

    final session = TrainingSession(
      id: '',
      theme: _titleController.text,
      type: _selectedType,
      date: DateTime.now(),
      performances: _performances.values.toList(),
      notes: _notesController.text,
    );

    await _db.saveTrainingSession(session);
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Séance d'entraînement enregistrée !")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Nouvelle Séance"),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: PremiumButton(
            text: "ENREGISTRER LA SÉANCE",
            onPressed: _save,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Informations Générales", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: "Titre de la séance",
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedType,
              decoration: const InputDecoration(
                labelText: "Type de séance",
                prefixIcon: Icon(Icons.category),
              ),
              items: _trainingTypes.map((type) => DropdownMenuItem(
                value: type,
                child: Text(type),
              )).toList(),
              onChanged: (val) => setState(() => _selectedType = val!),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: "Objectifs & Notes",
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Présences",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      final allPresent = _performances.values.every((p) => p.isPresent);
                      for (var p in widget.teamPlayers) {
                        _performances[p.id] = PlayerTrainingPerformance(
                          playerId: p.id, 
                          isPresent: !allPresent,
                        );
                      }
                    });
                  },
                  icon: Icon(_performances.values.every((p) => p.isPresent) ? Icons.deselect : Icons.select_all),
                  label: Text(_performances.values.every((p) => p.isPresent) ? "Aucun" : "Tous"),
                )
              ],
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.teamPlayers.length,
                separatorBuilder: (context, index) => const Divider(height: 1, indent: 16, endIndent: 16),
                itemBuilder: (context, index) {
                  final player = widget.teamPlayers[index];
                  final perf = _performances[player.id] ?? PlayerTrainingPerformance(playerId: player.id, isPresent: false);
                  
                  return Column(
                    children: [
                      CheckboxListTile(
                        title: Text(player.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: Text(player.position, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        value: perf.isPresent,
                        activeColor: AppColors.accent,
                        onChanged: (val) {
                          setState(() {
                            _performances[player.id] = perf.isPresent 
                                ? PlayerTrainingPerformance(playerId: player.id, isPresent: false)
                                : PlayerTrainingPerformance(playerId: player.id, isPresent: true);
                          });
                        },
                      ),
                      if (perf.isPresent)
                        Padding(
                          padding: const EdgeInsets.only(left: 32.0, right: 16.0, bottom: 8.0),
                          child: Column(
                            children: [
                              _buildRatingSlider("Physique", perf.physicalRating, (v) => _updatePerf(player.id, physicalRating: v)),
                              _buildRatingSlider("Technique", perf.technicalRating, (v) => _updatePerf(player.id, technicalRating: v)),
                              _buildRatingSlider("Mental", perf.mentalRating, (v) => _updatePerf(player.id, mentalRating: v)),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 100), // Space for bottom button
          ],
        ),
      ),
    );
  }

  void _updatePerf(String playerId, {int? physicalRating, int? technicalRating, int? mentalRating}) {
    setState(() {
      final old = _performances[playerId]!;
      _performances[playerId] = PlayerTrainingPerformance(
        playerId: old.playerId,
        isPresent: old.isPresent,
        physicalRating: physicalRating ?? old.physicalRating,
        technicalRating: technicalRating ?? old.technicalRating,
        mentalRating: mentalRating ?? old.mentalRating,
        notes: old.notes,
      );
    });
  }

  Widget _buildRatingSlider(String label, int? value, Function(int) onChanged) {
    return Row(
      children: [
        SizedBox(width: 80, child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: (value ?? 5).toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              activeColor: AppColors.accent,
              onChanged: (v) => onChanged(v.toInt()),
            ),
          ),
        ),
        SizedBox(width: 24, child: Text((value ?? 5).toString(), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold))),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../../../data/models/player_model.dart';
import '../../../data/services/database_service.dart';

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
      position: widget.player.position,
      photoUrl: widget.player.photoUrl,
      age: _age,
      strongFoot: _strongFoot,
      endurance: _endurance,
      rating: _rating,
    );
    await _db.updatePlayer(updatedPlayer);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.player.name),
        actions: [IconButton(icon: const Icon(Icons.check), onPressed: _save)],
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
        ],
      ),
    );
  }
}

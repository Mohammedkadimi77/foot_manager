import 'package:flutter/material.dart';
import '../../../data/models/player_model.dart';
import '../../../data/services/database_service.dart';

class AddPlayerScreen extends StatefulWidget {
  const AddPlayerScreen({super.key});

  @override
  State<AddPlayerScreen> createState() => _AddPlayerScreenState();
}

class _AddPlayerScreenState extends State<AddPlayerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _selectedPosition = 'DC'; // Position par défaut (Défenseur Central)
  
  final DatabaseService _db = DatabaseService();

  final List<String> _positions = ['GB', 'DC', 'DL', 'MC', 'MD', 'MO', 'AT'];

  void _submitData() async {
    if (_formKey.currentState!.validate()) {
      final newPlayer = Player(
        id: '', // Firestore générera l'ID automatiquement
        name: _nameController.text,
        position: _selectedPosition,
      );

      await _db.addPlayer(newPlayer);
      
      if (mounted) {
        Navigator.pop(context); // Retour à l'écran précédent après l'ajout
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Joueur ajouté avec succès !')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ajouter un Joueur")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Nom du joueur"),
                validator: (val) => val!.isEmpty ? "Entrez un nom" : null,
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField(
                value: _selectedPosition,
                items: _positions.map((pos) => DropdownMenuItem(value: pos, child: Text(pos))).toList(),
                onChanged: (val) => setState(() => _selectedPosition = val as String),
                decoration: const InputDecoration(labelText: "Poste"),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _submitData,
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                child: const Text("Enregistrer le joueur"),
              )
            ],
          ),
        ),
      ),
    );
  }
}
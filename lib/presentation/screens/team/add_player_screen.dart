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
  final _numberController = TextEditingController();
  String _selectedPosition = 'DC'; // Position par défaut (Défenseur Central)
  
  final DatabaseService _db = DatabaseService();

final List<String> _positions = ['GK', 'DC', 'DD', 'DG', 'MDC', 'MC', 'MOC', 'MG', 'MD', 'AIG', 'AID', 'AC', 'SA'];

  void _submitData() async {
    if (_formKey.currentState!.validate()) {
      final newPlayer = Player(
        id: '', // Firestore générera l'ID automatiquement
        name: _nameController.text,
        number: int.tryParse(_numberController.text) ?? 0,
        preferredPosition: _selectedPosition,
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
              const SizedBox(height: 16),
              TextFormField(
                controller: _numberController,
                decoration: const InputDecoration(labelText: "Numéro de maillot", hintText: "Ex: 10"),
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return "Entrez un numéro";
                  if (int.tryParse(val) == null) return "Entrez un nombre valide";
                  return null;
                },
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
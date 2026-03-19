import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../data/models/team_model.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/auth_service.dart';
import '../../../core/constants/colors.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _db = DatabaseService();
  final _auth = AuthService();

  bool _isLoading = true;
  bool _isSaving = false;

  TeamModel? _team;
  String? _logoBase64;

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _teamNameController = TextEditingController();
  final _teamInfoController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final team = await _db.getTeamProfile();
    if (team != null && mounted) {
      setState(() {
        _team = team;
        _firstNameController.text = team.coachFirstName;
        _lastNameController.text = team.coachLastName;
        _teamNameController.text = team.name;
        _teamInfoController.text = team.info;
        _logoBase64 = team.logoBase64;
        _isLoading = false;
      });
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _logoBase64 = base64Encode(bytes);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur image: $e")),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_team == null) return;
    setState(() => _isSaving = true);

    try {
      final updatedTeam = TeamModel(
        id: _team!.id,
        coachId: _team!.coachId,
        coachFirstName: _firstNameController.text.trim(),
        coachLastName: _lastNameController.text.trim(),
        name: _teamNameController.text.trim(),
        info: _teamInfoController.text.trim(),
        logoBase64: _logoBase64,
      );

      await _db.saveTeamProfile(updatedTeam);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profil mis à jour avec succès !")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur lors de la mise à jour: $e")),
        );
      }
    }

    if (mounted) {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final userEmail = FirebaseAuth.instance.currentUser?.email ?? 'Inconnu';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Mon Profil", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            tooltip: "Se déconnecter",
            onPressed: () async {
              await _auth.signOut();
              if (mounted) Navigator.pop(context); // Optional, Auth stream should handle redirection
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Informations Entraîneur", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textHeader)),
            const SizedBox(height: 16),
            TextField(
              controller: _firstNameController,
              decoration: const InputDecoration(labelText: "Prénom", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _lastNameController,
              decoration: const InputDecoration(labelText: "Nom", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: TextEditingController(text: userEmail),
              enabled: false, // Email is managed by Auth
              decoration: const InputDecoration(labelText: "Email (Non modifiable)", border: OutlineInputBorder()),
            ),
            
            const SizedBox(height: 32),
            const Text("Informations Équipe", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textHeader)),
            const SizedBox(height: 16),
            
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey[300],
                    backgroundImage: _logoBase64 != null 
                        ? MemoryImage(base64Decode(_logoBase64!)) 
                        : null,
                    child: _logoBase64 == null ? const Icon(Icons.groups, size: 50, color: Colors.grey) : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                      ),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _teamNameController,
              decoration: const InputDecoration(labelText: "Nom de l'équipe", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _teamInfoController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: "Description / Informations", border: OutlineInputBorder()),
            ),
            
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("SAUVEGARDER", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

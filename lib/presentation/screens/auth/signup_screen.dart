import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/database_service.dart';
import '../../../data/models/team_model.dart';
import '../../../data/models/player_model.dart';
import '../../../core/constants/colors.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _auth = AuthService();
  final _db = DatabaseService();

  int _currentStep = 0;

  // Controllers
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _teamNameController = TextEditingController();
  final _teamInfoController = TextEditingController();

  // State
  bool _isLoading = false;
  String? _logoBase64;
  List<Player> _importedPlayers = [];
  String? _excelFileName;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512, // resize to keep base64 string smaller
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

  Future<void> _pickExcelFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls', 'csv'],
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        var bytes = result.files.single.bytes!;
        var excel = Excel.decodeBytes(bytes);

        List<Player> playersList = [];

        for (var table in excel.tables.keys) {
          int rowIndex = 0;
          for (var row in excel.tables[table]?.rows ?? []) {
            if (rowIndex == 0) {
              // skip header row
              rowIndex++;
              continue;
            }

            if (row.isEmpty || row[0] == null) continue;

            String name = row[0]?.value?.toString() ?? 'Inconnu';
            String position = 'MC';
            if (row.length > 1 && row[1] != null && row[1]?.value != null) {
              position = row[1]!.value.toString();
            }
            int number = 0;
            if (row.length > 2 && row[2] != null && row[2]?.value != null) {
               number = int.tryParse(row[2]!.value.toString()) ?? 0;
            }

            playersList.add(Player(
              id: '', // Will be assigned by Firestore
              name: name,
              preferredPosition: position,
              number: number,
            ));
          }
        }

        setState(() {
          _importedPlayers = playersList;
          _excelFileName = result.files.single.name;
        });

        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("${playersList.length} joueurs trouvés !")),
           );
        }
      }
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur d'importation: \$e")),
         );
      }
    }
  }

  Future<void> _signup() async {
    if (_emailController.text.isEmpty || _passController.text.isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Veuillez entrer un email et mot de passe")),
        );
        return;
    }
    if (_firstNameController.text.isEmpty || _lastNameController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Veuillez entrer votre nom et prénom")),
        );
        return;
    }
    if (_teamNameController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Veuillez entrer un nom d'équipe")),
        );
        return;
    }

    setState(() => _isLoading = true);
    
    // 1. Create Auth User
    final user = await _auth.signUp(_emailController.text, _passController.text);
    
    if (user != null) {
      try {
        // 2. Save Team Profile
        final team = TeamModel(
          id: user.uid, // Could be anything, but we use coachId
          coachId: user.uid,
          coachFirstName: _firstNameController.text.trim(),
          coachLastName: _lastNameController.text.trim(),
          name: _teamNameController.text.trim(),
          info: _teamInfoController.text.trim(),
          logoBase64: _logoBase64,
        );
        await _db.saveTeamProfile(team);

        // 3. Batch insert players if imported
        if (_importedPlayers.isNotEmpty) {
           await _db.addPlayersBatch(_importedPlayers);
        }

        if (mounted) {
           Navigator.pop(context); // Retour au login
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text("Compte et équipe créés avec succès ! Connectez-vous.")),
           );
        }
      } catch (e) {
         if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Échec lors de la création de l'équipe: $e")),
            );
         }
      }
    } else {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text("Échec de l'inscription. Vérifiez email/pass.")),
         );
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  InputDecoration _customInputDeco(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.white.withOpacity(0.1),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.white24),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: AppColors.accent, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green[900],
      appBar: AppBar(
        title: const Text("Inscription"),
        backgroundColor: Colors.transparent, 
        elevation: 0, 
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20),
      ),
      body: Theme(
        data: ThemeData(
          canvasColor: Colors.green[900],
          colorScheme: ColorScheme.light(
            primary: AppColors.accent,
            onSurface: Colors.white,
          ),
        ),
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep < 2) {
              setState(() => _currentStep++);
            } else {
              _signup();
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              Navigator.pop(context);
            }
          },
          controlsBuilder: (BuildContext context, ControlsDetails details) {
            return Padding(
              padding: const EdgeInsets.only(top: 20.0),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : details.onStepContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: _isLoading 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                          : Text(_currentStep == 2 ? "S'INSCRIRE" : "SUIVANT"),
                    ),
                  ),
                  if (_currentStep > 0) const SizedBox(width: 12),
                  if (_currentStep > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isLoading ? null : details.onStepCancel,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text("RETOUR"),
                      ),
                    ),
                ],
              ),
            );
          },
          steps: [
            Step(
              title: const Text("Compte Entraîneur", style: TextStyle(color: Colors.white)),
              isActive: _currentStep >= 0,
              content: Column(
                children: [
                  TextField(
                    controller: _firstNameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _customInputDeco("Prénom"),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _lastNameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _customInputDeco("Nom"),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _emailController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _customInputDeco("Email"),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passController,
                    obscureText: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: _customInputDeco("Mot de passe"),
                  ),
                ],
              ),
            ),
            Step(
              title: const Text("Informations Équipe", style: TextStyle(color: Colors.white)),
              isActive: _currentStep >= 1,
              content: Column(
                children: [
                  TextField(
                    controller: _teamNameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _customInputDeco("Nom de l'équipe"),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _teamInfoController,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white),
                    decoration: _customInputDeco("Informations / Description"),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (_logoBase64 != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 12.0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              base64Decode(_logoBase64!),
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _pickImage,
                          icon: const Icon(Icons.image),
                          label: Text(_logoBase64 == null ? "Ajouter un Logo" : "Changer le Logo"),
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),
            Step(
              title: const Text("Importation Joueurs (Optionnel)", style: TextStyle(color: Colors.white)),
              isActive: _currentStep >= 2,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Vous pouvez importer un fichier Excel (.xlsx/.csv) contenant la liste de vos joueurs.",
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Format : Colonne 1: Nom, Colonne 2: Position (ex: MC), Colonne 3: Numéro",
                    style: TextStyle(color: Colors.amber, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _pickExcelFile,
                    icon: const Icon(Icons.file_upload),
                    label: const Text("Choisir un fichier Excel"),
                  ),
                  if (_excelFileName != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Fichier: $_excelFileName", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          Text("${_importedPlayers.length} joueurs prêts à être ajoutés", style: const TextStyle(color: Colors.greenAccent)),
                        ],
                      ),
                    ),
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

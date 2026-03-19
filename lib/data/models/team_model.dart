import 'package:cloud_firestore/cloud_firestore.dart';

class TeamModel {
  final String id;
  final String coachId;
  final String coachFirstName;
  final String coachLastName;
  final String name;
  final String info;
  final String? logoBase64;

  const TeamModel({
    required this.id,
    required this.coachId,
    required this.coachFirstName,
    required this.coachLastName,
    required this.name,
    this.info = '',
    this.logoBase64,
  });

  factory TeamModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TeamModel(
      id: doc.id,
      coachId: data['coachId'] ?? '',
      coachFirstName: data['coachFirstName'] ?? '',
      coachLastName: data['coachLastName'] ?? '',
      name: data['name'] ?? '',
      info: data['info'] ?? '',
      logoBase64: data['logoBase64'],
    );
  }

  Map<String, dynamic> toFirestore() => {
    'coachId': coachId,
    'coachFirstName': coachFirstName,
    'coachLastName': coachLastName,
    'name': name,
    'info': info,
    'logoBase64': logoBase64,
  };
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/player_model.dart';
import '../models/attendance_model.dart';
import '../models/training_session_model.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DatabaseService() {
    _db.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  CollectionReference get _playersRef => _db.collection('players');

  Future<void> addPlayer(Player player) async {
    try {
      await _playersRef.add(player.toMap());
    } catch (e) {
      print("Erreur lors de l'ajout du joueur: $e");
      rethrow;
    }
  }

  Future<void> updatePlayer(Player player) async {
    await _playersRef.doc(player.id).update(player.toMap());
  }

  Stream<List<Player>> getPlayersStream() {
    return _playersRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Player.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  Future<List<Player>> getPlayers() async {
    final snapshot = await _playersRef.get();
    return snapshot.docs.map((doc) {
      return Player.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }

  CollectionReference get _sessionsRef => _db.collection('sessions');

  Future<String> createSession({
    required String type, 
    required String formation,
  }) async {
    DocumentReference doc = await _sessionsRef.add({
      'type': type, 
      'formation': formation,
      'date': FieldValue.serverTimestamp(),
      'positions': {},
    });
    return doc.id;
  }

  Future<void> updatePlayerPositions(String sessionId, Map<String, dynamic> positions) async {
    await _sessionsRef.doc(sessionId).update({
      'positions': positions,
    });
  }

  Future<void> saveTacticalSession({
    required String title,
    required Map<String, Offset> positions,
    required String type,
  }) async {
    Map<String, dynamic> formattedPositions = {};
    positions.forEach((playerId, offset) {
      formattedPositions[playerId] = {
        'x': offset.dx,
        'y': offset.dy,
      };
    });

    await _db.collection('sessions').add({
      'title': title,
      'type': type,
      'date': FieldValue.serverTimestamp(),
      'positions': formattedPositions,
    });
  }

  Future<void> markAttendance(String sessionId, List<String> presentPlayerIds) async {
    await _db.collection('attendance').doc(sessionId).set({
      'presentPlayerIds': presentPlayerIds,
      'date': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Attendance>> getAttendanceStream() {
    return _db.collection('attendance').orderBy('date', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Attendance.fromMap(doc.data(), doc.id)).toList();
    });
  }

  // New Training Management Methods
  CollectionReference get _trainingRef => _db.collection('trainings');

  Future<void> saveTrainingSession(TrainingSession session) async {
    await _trainingRef.add(session.toMap());
  }

  Stream<List<TrainingSession>> getTrainingsStream() {
    return _trainingRef.orderBy('date', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return TrainingSession.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  Future<void> deleteTrainingSession(String id) async {
    await _trainingRef.doc(id).delete();
  }
}
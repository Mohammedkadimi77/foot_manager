import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/player_model.dart';
import '../models/match_model.dart';
import '../models/match_event_model.dart';
import '../models/training_session_model.dart';
import '../models/attendance_model.dart';
import '../models/player_goal_model.dart';
import '../models/team_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Service centralisé d'accès à Firestore.
///
/// Structure des collections :
///   players/            → joueurs
///   matches/            → matchs
///     └── events/       → événements (sub-collection)
///   training_sessions/  → séances d'entraînement
///   player_goals/       → objectifs personnalisés des joueurs
///   attendance/         → présences legacy (conservé pour compatibilité)
class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("Utilisateur non connecté");
    return user.uid;
  }

  DocumentReference get _userDoc => _db.collection('users').doc(_uid);

  DatabaseService() {
    _db.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PLAYERS  →  /players
  // ═══════════════════════════════════════════════════════════════════════════

  CollectionReference get _playersRef => _userDoc.collection('players');

  /// Ajouter un nouveau joueur
  Future<String> addPlayer(Player player) async {
    final doc = await _playersRef.add(player.toFirestore());
    return doc.id;
  }

  /// Mettre à jour un joueur existant
  Future<void> updatePlayer(Player player) async {
    await _playersRef.doc(player.id).update(player.toFirestore());
  }

  /// Supprimer un joueur
  Future<void> deletePlayer(String playerId) async {
    await _playersRef.doc(playerId).delete();
  }

  /// Add multiple players in a batch
  Future<void> addPlayersBatch(List<Player> players) async {
    final batch = _db.batch();
    for (var player in players) {
      final docRef = _playersRef.doc(); // Auto-generate ID
      batch.set(docRef, player.toFirestore());
    }
    await batch.commit();
  }

  /// Stream temps réel de la liste des joueurs
  Stream<List<Player>> getPlayersStream() {
    return _playersRef.snapshots().map((snap) =>
        snap.docs.map((d) => Player.fromFirestore(d)).toList());
  }

  /// Lecture ponctuelle de tous les joueurs
  Future<List<Player>> getPlayers() async {
    final snap = await _playersRef.get();
    return snap.docs.map((d) => Player.fromFirestore(d)).toList();
  }

  /// Incrémenter les stats d'un joueur (buts, passes, matchs)
  Future<void> incrementPlayerStats(String playerId, {
    int goals = 0,
    int assists = 0,
    int matchesPlayed = 0,
  }) async {
    await _playersRef.doc(playerId).update({
      'stats_summary.goals':          FieldValue.increment(goals),
      'stats_summary.assists':         FieldValue.increment(assists),
      'stats_summary.matches_played':  FieldValue.increment(matchesPlayed),
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MATCHES  →  /matches
  // ═══════════════════════════════════════════════════════════════════════════

  CollectionReference get _matchesRef => _userDoc.collection('matches');

  /// Créer un match avec sa composition (lineup)
  Future<String> saveMatch(MatchModel match) async {
    final doc = await _matchesRef.add(match.toFirestore());
    return doc.id;
  }

  /// Mettre à jour le score d'un match
  Future<void> updateMatchScore(String matchId, int teamScore, int opponentScore) async {
    await _matchesRef.doc(matchId).update({
      'score': {'team': teamScore, 'opponent': opponentScore},
    });
  }

  /// Mettre à jour la composition (lineup) d'un match
  Future<void> updateMatchLineup(String matchId, List<LineupEntry> lineup) async {
    await _matchesRef.doc(matchId).update({
      'lineup': lineup.map((e) => e.toMap()).toList(),
    });
  }

  /// Supprimer un match (et ses événements via batch)
  Future<void> deleteMatch(String matchId) async {
    final eventSnap = await _matchesRef.doc(matchId).collection('events').get();
    final batch = _db.batch();
    for (final doc in eventSnap.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_matchesRef.doc(matchId));
    await batch.commit();
  }

  /// Stream de tous les matchs (ordre chronologique inversé)
  Stream<List<MatchModel>> getMatchesStream() {
    return _matchesRef.orderBy('date', descending: true).snapshots().map(
      (snap) => snap.docs.map((d) => MatchModel.fromFirestore(d)).toList(),
    );
  }

  /// Sauvegarde d'une session tactique (rétrocompatibilité avec l'ancien code)
  Future<void> saveTacticalSession({
    required String title,
    required Map<String, Offset> positions,
    required String type,
  }) async {
    final formattedPositions = <String, dynamic>{};
    positions.forEach((playerId, offset) {
      formattedPositions[playerId] = {'x': offset.dx, 'y': offset.dy};
    });

    await _matchesRef.add({
      'title':     title,
      'type':      type,
      'date':      FieldValue.serverTimestamp(),
      'positions': formattedPositions,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MATCH EVENTS  →  /matches/{matchId}/events  (sub-collection)
  // ═══════════════════════════════════════════════════════════════════════════

  CollectionReference _eventsRef(String matchId) =>
      _matchesRef.doc(matchId).collection('events');

  /// Ajouter un événement (but, carton…) dans un match
  Future<String> addMatchEvent(MatchEvent event) async {
    final doc = await _eventsRef(event.matchId).add(event.toFirestore());
    return doc.id;
  }

  /// Stream temps réel des événements d'un match (triés par minute)
  Stream<List<MatchEvent>> getMatchEventsStream(String matchId) {
    return _eventsRef(matchId).orderBy('minute').snapshots().map((snap) =>
        snap.docs.map((d) => MatchEvent.fromFirestore(d, matchId)).toList());
  }

  /// Supprimer un événement
  Future<void> deleteMatchEvent(String matchId, String eventId) async {
    await _eventsRef(matchId).doc(eventId).delete();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TRAINING SESSIONS  →  /training_sessions
  // ═══════════════════════════════════════════════════════════════════════════

  CollectionReference get _trainingRef => _userDoc.collection('training_sessions');

  /// Enregistrer une nouvelle séance d'entraînement
  Future<String> saveTrainingSession(TrainingSession session) async {
    final doc = await _trainingRef.add(session.toFirestore());
    return doc.id;
  }

  /// Mettre à jour une séance existante
  Future<void> updateTrainingSession(TrainingSession session) async {
    await _trainingRef.doc(session.id).update(session.toFirestore());
  }

  /// Supprimer une séance
  Future<void> deleteTrainingSession(String id) async {
    await _trainingRef.doc(id).delete();
  }

  /// Stream temps réel des séances (ordre chronologique inversé)
  Stream<List<TrainingSession>> getTrainingsStream() {
    return _trainingRef.orderBy('date', descending: true).snapshots().map(
      (snap) => snap.docs.map((d) => TrainingSession.fromFirestore(d)).toList(),
    );
  }

  /// Obtenir toutes les séances (non-stream)
  Future<List<TrainingSession>> getAllTrainings() async {
    final snap = await _trainingRef.get();
    return snap.docs.map((d) => TrainingSession.fromFirestore(d)).toList();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PLAYER GOALS  →  /player_goals
  // ═══════════════════════════════════════════════════════════════════════════

  CollectionReference get _goalsRef => _userDoc.collection('player_goals');

  Future<String> addPlayerGoal(PlayerGoal goal) async {
    final doc = await _goalsRef.add(goal.toFirestore());
    return doc.id;
  }

  Future<void> updatePlayerGoal(PlayerGoal goal) async {
    await _goalsRef.doc(goal.id).update(goal.toFirestore());
  }

  Stream<List<PlayerGoal>> getPlayerGoalsStream(String playerId) {
    return _goalsRef
        .where('player_id', isEqualTo: playerId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => PlayerGoal.fromFirestore(d)).toList());
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ATTENDANCE LEGACY  →  /attendance  (conservé pour rétrocompatibilité)
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> markAttendance(String sessionId, List<String> presentPlayerIds) async {
    await _userDoc.collection('attendance').doc(sessionId).set({
      'presentPlayerIds': presentPlayerIds,
      'date':             FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Attendance>> getAttendanceStream() {
    return _userDoc.collection('attendance').orderBy('date', descending: true).snapshots().map(
      (snap) => snap.docs.map((d) => Attendance.fromMap(d.data(), d.id)).toList(),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TEAMS  →  /teams
  // ═══════════════════════════════════════════════════════════════════════════

  CollectionReference get _teamsRef => _db.collection('teams');

  Future<void> saveTeamProfile(TeamModel team) async {
    // We use the coachId as the document ID for a 1-to-1 relationship
    await _teamsRef.doc(team.coachId).set(team.toFirestore());
  }

  Future<TeamModel?> getTeamProfile() async {
    try {
      final doc = await _teamsRef.doc(_uid).get();
      if (doc.exists) {
        return TeamModel.fromFirestore(doc);
      }
    } catch (e) {
      print("Error getting team profile: $e");
    }
    return null;
  }
}
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:screenshot/screenshot.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/models/player_model.dart';
import '../../../data/models/match_model.dart';
import '../../../data/models/match_event_model.dart';
import '../../../core/constants/colors.dart';
import 'package:intl/intl.dart';
import '../../widgets/drag_drop/flexible_draggable.dart';
import '../../widgets/drag_drop/flexible_drag_target.dart';
import '../../../data/services/database_service.dart';
import '../../widgets/premium_button.dart';
import '../../widgets/premium_button.dart';
import '../../widgets/tactical_player_icon.dart';
import 'dart:math' as math;
enum PitchPattern { plain, lines, circles, checkered }
enum PitchView { full, cornerLeft, cornerRight, freeKick }
enum TeamMentality { balanced, offensive, defensive }
enum PlayFocus { mixed, left, center, right }

class TacticalScreen extends StatefulWidget {
  final List<Player> teamPlayers;
  final Map<String, Offset>? initialPositions;

  const TacticalScreen({super.key, required this.teamPlayers, this.initialPositions});

  @override
  State<TacticalScreen> createState() => _TacticalScreenState();
}

class _TacticalScreenState extends State<TacticalScreen> {
  final DatabaseService _db = DatabaseService();
  final ScreenshotController _screenshotController = ScreenshotController();
  final GlobalKey _pitchKey = GlobalKey();
  Set<String> benchedPlayerIds = {};
  
  // Tactical Drawing State
  bool isDrawingMode = false;
  List<List<Offset>> drawingPaths = [];
  List<Offset> currentPath = [];

  // Simulation State
  bool isSimulating = false;
  bool isCustomSimulating = false;
  List<Offset>? simulationSlots;

  // Custom Paths
  bool isPathMode = false;
  Map<int, List<Offset>> customPlayerPaths = {};
  int? activePathSlot;
  List<Offset> currentRelativePath = [];

  // Multi-Formation Slot Definitions
  static final Map<String, List<Offset>> _formations = {
    "4-3-3": [
      const Offset(0.5, 0.9),  // GK
      const Offset(0.15, 0.7), // LB
      const Offset(0.38, 0.72), // CB1
      const Offset(0.62, 0.72), // CB2
      const Offset(0.85, 0.7), // RB
      const Offset(0.5, 0.55), // CDM
      const Offset(0.3, 0.4),  // CM1
      const Offset(0.7, 0.4),  // CM2
      const Offset(0.2, 0.22), // LW
      const Offset(0.8, 0.22), // RW
      const Offset(0.5, 0.1),  // ST
    ],
    "4-4-2": [
      const Offset(0.5, 0.9), // GK
      const Offset(0.15, 0.7), const Offset(0.38, 0.72), const Offset(0.62, 0.72), const Offset(0.85, 0.7), // DEF
      const Offset(0.15, 0.45), const Offset(0.38, 0.45), const Offset(0.62, 0.45), const Offset(0.85, 0.45), // MID
      const Offset(0.38, 0.15), const Offset(0.62, 0.15), // ATT
    ],
    "3-5-2": [
      const Offset(0.5, 0.9), // GK
      const Offset(0.25, 0.72), const Offset(0.5, 0.72), const Offset(0.75, 0.72), // DEF
      const Offset(0.15, 0.45), const Offset(0.32, 0.45), const Offset(0.5, 0.45), const Offset(0.68, 0.45), const Offset(0.85, 0.45), // MID
      const Offset(0.38, 0.15), const Offset(0.62, 0.15), // ATT
    ],
    "4-2-3-1": [
      const Offset(0.5, 0.9), // GK
      const Offset(0.15, 0.7), const Offset(0.38, 0.72), const Offset(0.62, 0.72), const Offset(0.85, 0.7), // DEF
      const Offset(0.35, 0.52), const Offset(0.65, 0.52), // CDM
      const Offset(0.2, 0.32), const Offset(0.5, 0.3), const Offset(0.8, 0.32), // AM
      const Offset(0.5, 0.1), // ST
    ],
    "5-4-1": [
      const Offset(0.5, 0.9), // GK
      const Offset(0.12, 0.7), const Offset(0.3, 0.72), const Offset(0.5, 0.72), const Offset(0.7, 0.72), const Offset(0.88, 0.7), // DEF
      const Offset(0.2, 0.45), const Offset(0.4, 0.45), const Offset(0.6, 0.45), const Offset(0.8, 0.45), // MID
      const Offset(0.5, 0.15), // ST
    ],
    "3-4-3": [
      const Offset(0.5, 0.9), // GK
      const Offset(0.25, 0.72), const Offset(0.5, 0.72), const Offset(0.75, 0.72), // DEF
      const Offset(0.15, 0.48), const Offset(0.38, 0.48), const Offset(0.62, 0.48), const Offset(0.85, 0.48), // MID
      const Offset(0.2, 0.18), const Offset(0.5, 0.1), const Offset(0.8, 0.18), // ATT
    ],
    "4-2-2-2": [
      const Offset(0.5, 0.9), // GK
      const Offset(0.15, 0.7), const Offset(0.38, 0.72), const Offset(0.62, 0.72), const Offset(0.85, 0.7), // DEF
      const Offset(0.35, 0.5), const Offset(0.65, 0.5), // CDM
      const Offset(0.35, 0.3), const Offset(0.65, 0.3), // AM
      const Offset(0.38, 0.1), const Offset(0.62, 0.1), // ST
    ],
  };

  String currentFormation = "4-3-3";
  bool isMoveMode = false;
  PitchPattern currentPattern = PitchPattern.lines;
  PitchView currentView = PitchView.full;
  TeamMentality teamMentality = TeamMentality.balanced;
  PlayFocus playFocus = PlayFocus.mixed;
  Offset ballPosition = const Offset(0.5, 0.5);
  Map<String, List<Offset>> customFormations = {};

  /// Returns base formation slots (user-customized or default).
  List<Offset> get _baseSlots => customFormations[currentFormation] ?? _formations[currentFormation]!;

  /// Returns slots with mentality + focus offsets applied (slot 0 = GK, never moved).
  List<Offset> get _currentSlots {
    if (simulationSlots != null) return simulationSlots!;
    return _applyInstructionEffect(_baseSlots);
  }

  // Map slot index to player ID (null if empty)
  Map<int, String?> slotOccupants = {};
  
  // Persistence Keys
  static const String _keyBenchedIds = "match_benched_ids";
  static const String _keyFormation = "match_formation";
  static const String _keyCustomFormations = "match_custom_formations";
  static const String _keyPitchPattern = "pitch_pattern";
  static const String _keyBallPosition = "match_ball_pos";
  static const String _keyPitchView = "pitch_view";
  static const String _keyMentality = "team_mentality";
  static const String _keyFocus = "play_focus";

  @override
  void initState() {
    super.initState();
    // Initialize custom formations with defaults
    _formations.forEach((key, value) {
      customFormations[key] = List.from(value);
    });

    // Initialize slots (max 11)
    for (int i = 0; i < 11; i++) {
      slotOccupants[i] = null;
    }
    _loadMatchState();
  }

  @override
  void didUpdateWidget(TacticalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = oldWidget.teamPlayers.map((p) => p.id).toSet();
    final newIds = widget.teamPlayers.map((p) => p.id).toSet();

    if (oldIds.length != newIds.length || !oldIds.containsAll(newIds)) {
      setState(() {
        bool changed = false;
        
        // Remove deleted players from slots
        for (int i = 0; i < 11; i++) {
          final id = slotOccupants[i];
          if (id != null && !newIds.contains(id)) {
            slotOccupants[i] = null;
            changed = true;
          }
        }

        // Remove deleted players from bench
        int benchCount = benchedPlayerIds.length;
        benchedPlayerIds.retainWhere((id) => newIds.contains(id));
        if (benchedPlayerIds.length != benchCount) changed = true;

        // Add any new players directly to the bench
        final occupiedIds = slotOccupants.values.where((id) => id != null).toSet();
        for (var p in widget.teamPlayers) {
          if (!occupiedIds.contains(p.id) && !benchedPlayerIds.contains(p.id)) {
            benchedPlayerIds.add(p.id);
            changed = true;
          }
        }

        if (changed) {
          _saveMatchState();
        }
      });
    }
  }

  Future<void> _loadMatchState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      final savedBenched = prefs.getStringList(_keyBenchedIds) ?? [];
      benchedPlayerIds = savedBenched.toSet();
      currentFormation = prefs.getString(_keyFormation) ?? "4-3-3";
      
      final patternIndex = prefs.getInt(_keyPitchPattern) ?? PitchPattern.lines.index;
      currentPattern = PitchPattern.values[patternIndex];
      
      final viewIndex = prefs.getInt(_keyPitchView) ?? PitchView.full.index;
      currentView = PitchView.values[viewIndex];

      final mentalityIndex = prefs.getInt(_keyMentality) ?? TeamMentality.balanced.index;
      teamMentality = TeamMentality.values[mentalityIndex];

      final focusIndex = prefs.getInt(_keyFocus) ?? PlayFocus.mixed.index;
      playFocus = PlayFocus.values[focusIndex];

      final ballPosStr = prefs.getString(_keyBallPosition);
      if (ballPosStr != null) {
        final parts = ballPosStr.split(',');
        ballPosition = Offset(double.parse(parts[0]), double.parse(parts[1]));
      }

      // Load custom coordinates
      _formations.keys.forEach((name) {
        final data = prefs.getStringList("custom_$name");
        if (data != null && data.length == _formations[name]!.length) {
          customFormations[name] = data.map((s) {
            final parts = s.split(',');
            return Offset(double.parse(parts[0]), double.parse(parts[1]));
          }).toList();
        }
      });

      // Load slot assignments if any (we'll use a simple index-based storage)
        for (int i = 0; i < 11; i++) {
          slotOccupants[i] = prefs.getString("slot_$i");
        }

      // Cleanup logic: Ensure players in slots aren't marked as benched
      for (var entry in slotOccupants.entries) {
        if (entry.value != null) {
          benchedPlayerIds.remove(entry.value);
        }
      }

      // Cleanup logic: Ensure deleted players are removed from preferences
      final validIds = widget.teamPlayers.map((p) => p.id).toSet();
      for (int i = 0; i < 11; i++) {
        final id = slotOccupants[i];
        if (id != null && !validIds.contains(id)) {
          slotOccupants[i] = null;
        }
      }
      benchedPlayerIds.retainWhere((id) => validIds.contains(id));
      
      // If slots are empty and we have players, auto-fill first 11
      if (slotOccupants.values.every((v) => v == null)) {
        final available = widget.teamPlayers.take(11).toList();
        for (int i = 0; i < available.length; i++) {
          slotOccupants[i] = available[i].id;
          benchedPlayerIds.remove(available[i].id);
        }
        for (int i = 11; i < widget.teamPlayers.length; i++) {
          benchedPlayerIds.add(widget.teamPlayers[i].id);
        }
      }
    });
  }

  Future<void> _saveMatchState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyBenchedIds, benchedPlayerIds.toList());
    await prefs.setString(_keyFormation, currentFormation);
    await prefs.setInt(_keyPitchPattern, currentPattern.index);
    await prefs.setInt(_keyPitchView, currentView.index);
    await prefs.setInt(_keyMentality, teamMentality.index);
    await prefs.setInt(_keyFocus, playFocus.index);
    await prefs.setString(_keyBallPosition, "${ballPosition.dx},${ballPosition.dy}");
    
    // Save custom formation coordinates
    customFormations.forEach((name, slots) {
      final data = slots.map((o) => "${o.dx},${o.dy}").toList();
      prefs.setStringList("custom_$name", data);
    });

    for (int i = 0; i < 11; i++) {
      if (slotOccupants[i] != null) {
        await prefs.setString("slot_$i", slotOccupants[i]!);
      } else {
        await prefs.remove("slot_$i");
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }


  Future<void> _exportTactics() async {
    final image = await _screenshotController.capture();
    if (image != null) {
      final directory = await getTemporaryDirectory();
      final imagePath = await File('${directory.path}/tactique.png').create();
      await imagePath.writeAsBytes(image);
      
      await Share.shareXFiles([XFile(imagePath.path)], text: 'Ma tactique Foot Manager');
    }
  }

  void _saveCurrentSession() async {
    String sessionName = "Session du ${DateFormat('dd/MM').format(DateTime.now())}";
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Sauvegarder la séance"),
        content: TextField(
          decoration: const InputDecoration(
            labelText: "Nom de la séance",
            hintText: "ex: Tactique Finale vs PSG",
          ),
          onChanged: (value) => sessionName = value,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("ANNULER")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              await _db.saveTacticalSession(
                title: sessionName,
                positions: _getPositionsForSave(),
                type: "Match",
              );
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Tactique enregistrée avec succès !")),
                );
              }
            },
            child: const Text("SAUVEGARDER", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tableau Tactique"),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: _exportTactics,
          ),
          IconButton(
            icon: const Icon(Icons.save_outlined),
            onPressed: _saveCurrentSession,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              Expanded(
                child: Container(
                  key: _pitchKey,
                  width: constraints.maxWidth,
                  color: AppColors.pitchGreen,
                  child: FlexibleDragTarget<Player>(
                    onAccept: (details) {
                      final droppedPlayer = details.data;
                      // Only assign if not already in a slot (bench to pitch drop)
                      bool inSlot = false;
                      for (var id in slotOccupants.values) {
                        if (id == droppedPlayer.id) {
                          inSlot = true;
                          break;
                        }
                      }
                      
                      if (!inSlot) {
                        int emptySlot = -1;
                        for (int i = 0; i < _currentSlots.length; i++) {
                          if (slotOccupants[i] == null) {
                            emptySlot = i;
                            break;
                          }
                        }
                        
                        if (emptySlot != -1) {
                          setState(() {
                            slotOccupants[emptySlot] = droppedPlayer.id;
                            benchedPlayerIds.remove(droppedPlayer.id);
                          });
                          _saveMatchState();
                        }
                      }
                    },
                    builder: (context, candidateData, rejectedData) {
                      // Calculate Pitch Transformation for Set Pieces
                      double scale = 1.0;
                      Offset offset = Offset.zero;
                      
                      if (currentView == PitchView.cornerLeft) {
                        scale = 2.0;
                        offset = const Offset(0.4, 0.4);
                      } else if (currentView == PitchView.cornerRight) {
                        scale = 2.0;
                        offset = const Offset(-0.4, 0.4);
                      } else if (currentView == PitchView.freeKick) {
                        scale = 1.8;
                        offset = const Offset(0, 0.3);
                      }

                      return Screenshot(
                        controller: _screenshotController,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeInOutExpo,
                          transform: Matrix4.identity()
                            ..translate(offset.dx * constraints.maxWidth * scale, offset.dy * (constraints.maxHeight - 120) * scale)
                            ..scale(scale),
                          transformAlignment: Alignment.center,
                          child: Stack(
                            children: [
                              _buildPitchLines(constraints.maxWidth, constraints.maxHeight - 120),
                              
                                // Drawing Layer
                                if (isDrawingMode || drawingPaths.isNotEmpty)
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: DrawingPainter(
                                        paths: drawingPaths,
                                        currentPath: currentPath,
                                      ),
                                    ),
                                  ),
                                  
                              // Drawing Layer for Custom Paths
                              if (isPathMode || customPlayerPaths.isNotEmpty)
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: PathPainter(
                                      paths: customPlayerPaths.values.toList(),
                                      currentPath: currentRelativePath,
                                      pitchSize: Size(constraints.maxWidth, constraints.maxHeight - 120),
                                    ),
                                  ),
                                ),
                              
                              // Interaction layer for drawing paths
                              if (isPathMode)
                                Positioned.fill(
                                  child: GestureDetector(
                                    onPanStart: (details) {
                                      final pitchWidth = constraints.maxWidth;
                                      final pitchHeight = constraints.maxHeight - 120;
                                      final relX = details.localPosition.dx / pitchWidth;
                                      final relY = details.localPosition.dy / pitchHeight;
                                      
                                      int? closestSlot;
                                      double minDistance = 0.08; 
                                      for (int i = 0; i < _currentSlots.length; i++) {
                                        if (slotOccupants[i] != null) {
                                          final slotPos = _currentSlots[i];
                                          final dist = (slotPos - Offset(relX, relY)).distance;
                                          if (dist < minDistance) {
                                            minDistance = dist;
                                            closestSlot = i;
                                          }
                                        }
                                      }
                                      if (closestSlot != null) {
                                        setState(() {
                                          activePathSlot = closestSlot;
                                          currentRelativePath = [Offset(relX, relY)];
                                        });
                                      }
                                    },
                                    onPanUpdate: (details) {
                                      if (activePathSlot != null) {
                                        final pitchWidth = constraints.maxWidth;
                                        final pitchHeight = constraints.maxHeight - 120;
                                        setState(() => currentRelativePath.add(Offset(
                                          (details.localPosition.dx / pitchWidth).clamp(0.02, 0.98),
                                          (details.localPosition.dy / pitchHeight).clamp(0.02, 0.98),
                                        )));
                                      }
                                    },
                                    onPanEnd: (details) {
                                      if (activePathSlot != null) {
                                        setState(() {
                                          customPlayerPaths[activePathSlot!] = List.from(currentRelativePath);
                                          activePathSlot = null;
                                          currentRelativePath = [];
                                        });
                                      }
                                    },
                                    onPanCancel: () {
                                      setState(() {
                                        activePathSlot = null;
                                        currentRelativePath = [];
                                      });
                                    },
                                  ),
                                ),
                              
                                // Interaction layer for drawing
                                if (isDrawingMode)
                                  Positioned.fill(
                                    child: GestureDetector(
                                      onPanStart: (details) => setState(() => currentPath = [details.localPosition]),
                                      onPanUpdate: (details) => setState(() => currentPath.add(details.localPosition)),
                                      onPanEnd: (details) => setState(() {
                                        drawingPaths.add(List.from(currentPath));
                                        currentPath = [];
                                      }),
                                    ),
                                  ),
                                
                              // Ball
                              _buildBall(constraints),

                              // Tactical Slots Rendering
                              ...List.generate(_currentSlots.length, (index) {
                                final pos = _currentSlots[index];
                                final playerId = slotOccupants[index];
                                final player = (playerId != null && widget.teamPlayers.any((p) => p.id == playerId))
                                  ? widget.teamPlayers.firstWhere((p) => p.id == playerId)
                                  : null;
                                
                                return _buildTacticalSlot(index, pos, player, constraints);
                              }),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              _buildBench(constraints),
            ],
          );
        },
      ),
      floatingActionButton: _buildSideActions(),
    );
  }



  Widget _buildTacticalSlot(int index, Offset pos, Player? player, BoxConstraints constraints) {
    final pitchHeight = constraints.maxHeight - 120;
    return AnimatedPositioned(
      duration: isCustomSimulating ? const Duration(milliseconds: 2000) : const Duration(milliseconds: 600),
      curve: isCustomSimulating ? Curves.linear : Curves.easeInOutCubic,
      left: pos.dx * constraints.maxWidth - 22,
      top: pos.dy * pitchHeight - 22,
      child: isMoveMode
          ? Draggable<int>(
              data: index,
              feedback: _buildPlaceholder(player?.position ?? "?", isDragging: true),
              childWhenDragging: Opacity(opacity: 0.2, child: _buildPlaceholder(player?.position ?? "?")),
              onDragEnd: (details) {
                final RenderBox? pitchBox = _pitchKey.currentContext?.findRenderObject() as RenderBox?;
                if (pitchBox == null) return;
                final localOffset = pitchBox.globalToLocal(details.offset);
                final pitchWidth = constraints.maxWidth;
                final pitchHeight = constraints.maxHeight - 100;
                
                setState(() {
                  final rawPos = Offset(
                    (localOffset.dx + 25) / pitchWidth,
                    (localOffset.dy + 25) / pitchHeight,
                  );
                  customFormations[currentFormation]![index] = Offset(
                    rawPos.dx.clamp(0.05, 0.95),
                    rawPos.dy.clamp(0.05, 0.95),
                  );
                });
                _saveMatchState();
              },
              child: _buildPlaceholder(player?.position ?? "?", isEditing: true),
            )
          : FlexibleDragTarget<Player>(
              onAccept: (details) {
          final incomingPlayer = details.data;
          setState(() {
            // If dragging from another slot, free that slot
            int? oldSlot;
            for (var entry in slotOccupants.entries) {
              if (entry.value == incomingPlayer.id) {
                oldSlot = entry.key;
                break;
              }
            }

            if (player != null) {
              // Swap: if slot was occupied, the old occupant goes where the new one came from, or to bench
              if (oldSlot != null) {
                slotOccupants[oldSlot] = player.id;
              } else {
                benchedPlayerIds.add(player.id);
              }
            } else {
              // If it was a new player (from bench)
              if (oldSlot != null) {
                slotOccupants[oldSlot] = null;
              }
            }

            slotOccupants[index] = incomingPlayer.id;
            benchedPlayerIds.remove(incomingPlayer.id);
          });
          _saveMatchState();
        },
        builder: (context, candidateData, rejectedData) {
          return player != null
              ? FlexibleDraggable<Player>(
                  data: player,
                  feedback: TacticalPlayerIcon(player: player, position: pos),
                  childWhenDragging: Opacity(
                    opacity: 0.2,
                    child: _buildPlaceholder(player.position),
                  ),
                  onDragEnd: (details) {
                    final RenderBox? pitchBox = _pitchKey.currentContext?.findRenderObject() as RenderBox?;
                    if (pitchBox == null) return;
                    final localOffset = pitchBox.globalToLocal(details.offset);
                    if (localOffset.dy > pitchHeight) {
                      setState(() {
                         slotOccupants[index] = null;
                         benchedPlayerIds.add(player.id);
                      });
                      _saveMatchState();
                    }
                  },
                    child: TacticalPlayerIcon(player: player, position: pos),
                )
              : _buildPlaceholder("?");
        },
      ),
    );
  }

  Widget _buildPlaceholder(String label, {bool isEditing = false, bool isDragging = false}) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: isEditing ? AppColors.accent.withOpacity(0.3) : Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isEditing ? AppColors.accent : Colors.white24, 
          width: isEditing ? 2 : 1.5,
        ),
        boxShadow: isDragging ? [BoxShadow(color: Colors.black45, blurRadius: 10, spreadRadius: 2)] : null,
      ),
      child: Center(
        child: Icon(
          isEditing ? Icons.open_with_rounded : Icons.person_outline_rounded,
          color: isEditing ? AppColors.accent : Colors.white.withOpacity(0.3),
          size: 30,
        ),
      ),
    );
  }

  Widget _buildBench(BoxConstraints constraints) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: FlexibleDragTarget<Player>(
        onAccept: (details) {
          final player = details.data;
          setState(() {
            // Remove from any slot it was in
            for (int i = 0; i < 11; i++) {
              if (slotOccupants[i] == player.id) {
                slotOccupants[i] = null;
              }
            }
            benchedPlayerIds.add(player.id);
          });
          _saveMatchState();
        },
        builder: (context, candidateData, rejectedData) {
          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 8, bottom: 4),
                child: Text("BANC DE TOUCHE", style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
              ),
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: widget.teamPlayers.where((p) => benchedPlayerIds.contains(p.id)).map((player) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: FlexibleDraggable<Player>(
                        data: player,
                        feedback: TacticalPlayerIcon(player: player, position: Offset.zero),
                        childWhenDragging: Opacity(opacity: 0.3, child: TacticalPlayerIcon(player: player, position: Offset.zero)),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              // Auto-find first empty slot
                              int emptySlot = -1;
                              for(int i=0; i<11; i++) {
                                if (slotOccupants[i] == null) {
                                  emptySlot = i;
                                  break;
                                }
                              }
                              
                              if (emptySlot != -1) {
                                slotOccupants[emptySlot] = player.id;
                                benchedPlayerIds.remove(player.id);
                              }
                            });
                            _saveMatchState();
                          },
                          child: TacticalPlayerIcon(player: player, position: Offset.zero),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBall(BoxConstraints constraints) {
    final pitchHeight = constraints.maxHeight - 120;
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300),
      left: ballPosition.dx * constraints.maxWidth - 12,
      top: ballPosition.dy * pitchHeight - 12,
      child: Draggable<String>(
        data: 'ball',
        feedback: _ballIcon(isDragging: true),
        childWhenDragging: Opacity(opacity: 0.3, child: _ballIcon()),
        onDragEnd: (details) {
          final RenderBox? pitchBox = _pitchKey.currentContext?.findRenderObject() as RenderBox?;
          if (pitchBox == null) return;
          final localOffset = pitchBox.globalToLocal(details.offset);
          setState(() {
            ballPosition = Offset(
              ((localOffset.dx + 12) / constraints.maxWidth).clamp(0.02, 0.98),
              ((localOffset.dy + 12) / pitchHeight).clamp(0.02, 0.98),
            );
          });
          _saveMatchState();
        },
        child: _ballIcon(),
      ),
    );
  }

  Widget _ballIcon({bool isDragging = false}) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDragging ? 0.5 : 0.3), blurRadius: 6, offset: const Offset(0, 2)),
        ],
        border: Border.all(color: Colors.black12, width: 1),
      ),
      child: const Center(
        child: Icon(Icons.sports_soccer, size: 18, color: Colors.black87),
      ),
    );
  }

  Widget _buildSideActions() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        _sideFab(
          icon: Icons.save_alt_rounded,
          color: Colors.amber[700]!,
          onPressed: _showSaveMatchDialog,
          heroTag: "save_match",
        ),
        const SizedBox(height: 12),
        _sideFab(
          icon: Icons.psychology_alt_rounded,
          color: Colors.blueAccent,
          onPressed: _showTeamInstructionsMenu,
          heroTag: "instructions",
        ),
        const SizedBox(height: 12),
        _sideFab(
          icon: Icons.ads_click_rounded,
          color: AppColors.accent,
          onPressed: _showSetPieceMenu,
          heroTag: "set_piece",
        ),
        const SizedBox(height: 12),
        _sideFab(
          icon: isSimulating ? Icons.stop_circle_outlined : Icons.movie_creation_outlined,
          color: Colors.purpleAccent,
          onPressed: isSimulating ? () {} : _showSimulationMenu,
          heroTag: "simulation",
        ),
        const SizedBox(height: 12),
        _sideFab(
          icon: isMoveMode ? Icons.check_circle_outline : Icons.open_with_rounded,
          color: isMoveMode ? Colors.greenAccent : Colors.white,
          onPressed: () => setState(() => isMoveMode = !isMoveMode),
          heroTag: "move",
        ),
        const SizedBox(height: 12),
        _sideFab(
          icon: isPathMode ? Icons.close : Icons.route_outlined,
          color: isPathMode ? Colors.cyan : Colors.white,
          onPressed: () => setState(() => isPathMode = !isPathMode),
          heroTag: "path_mode",
        ),
        const SizedBox(height: 12),
        if (customPlayerPaths.isNotEmpty) ...[
          _sideFab(
            icon: Icons.layers_clear_outlined,
            color: Colors.redAccent,
            onPressed: () => setState(() => customPlayerPaths.clear()),
            heroTag: "clear_paths",
          ),
          const SizedBox(height: 12),
        ],
        if (customPlayerPaths.isNotEmpty && !isCustomSimulating && !isSimulating) ...[
          _sideFab(
            icon: Icons.play_arrow_rounded,
            color: Colors.lightGreenAccent,
            onPressed: _runCustomSimulation,
            heroTag: "play_custom_sim",
          ),
          const SizedBox(height: 12),
        ],
        _sideFab(
          icon: isDrawingMode ? Icons.close : Icons.edit_outlined,
          color: isDrawingMode ? Colors.orange : Colors.white,
          onPressed: () => setState(() => isDrawingMode = !isDrawingMode),
          heroTag: "draw",
        ),
        const SizedBox(height: 12),
        if (drawingPaths.isNotEmpty) ...[
          _sideFab(
            icon: Icons.delete_sweep_outlined,
            color: Colors.redAccent,
            onPressed: () => setState(() => drawingPaths.clear()),
            heroTag: "clear",
          ),
          const SizedBox(height: 12),
        ],
        _sideFab(
          icon: Icons.grid_3x3_rounded,
          color: AppColors.accent,
          onPressed: _showFormationMenu,
          heroTag: "formation",
        ),
        const SizedBox(height: 12),
        _sideFab(
          icon: Icons.grass_rounded,
          color: Colors.green[700]!,
          onPressed: _showPitchPatternMenu,
          heroTag: "pitch_pattern",
        ),
      ],
    );
  }

  void _showSetPieceMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.secondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Simulation Coups de Pied Arrêtés", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _viewOption(PitchView.full, Icons.zoom_out_map_rounded, "Normal"),
                _viewOption(PitchView.cornerLeft, Icons.turn_left_rounded, "Corner G"),
                _viewOption(PitchView.cornerRight, Icons.turn_right_rounded, "Corner D"),
                _viewOption(PitchView.freeKick, Icons.sports_rounded, "Coup Franc"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _viewOption(PitchView v, IconData icon, String label) {
    bool isSelected = currentView == v;
    return InkWell(
      onTap: () {
        setState(() {
          currentView = v;
          // Pre-position ball for convenience
          if (v == PitchView.cornerLeft) ballPosition = const Offset(0.05, 0.05);
          if (v == PitchView.cornerRight) ballPosition = const Offset(0.95, 0.05);
          if (v == PitchView.freeKick) ballPosition = const Offset(0.5, 0.25);
        });
        _saveMatchState();
        Navigator.pop(context);
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.accent : Colors.white10,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: isSelected ? Colors.white : Colors.white54),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ],
      ),
    );
  }

  Future<void> _runCustomSimulation() async {
    if (isCustomSimulating || customPlayerPaths.isEmpty) return;
    setState(() => isCustomSimulating = true);

    setState(() {
      simulationSlots = List.from(_baseSlots);
      for (var entry in customPlayerPaths.entries) {
         if (entry.key < simulationSlots!.length) {
            simulationSlots![entry.key] = entry.value.last;
         }
      }
    });

    await Future.delayed(const Duration(milliseconds: 2500)); 
    
    if (!mounted) return;
    setState(() {
      simulationSlots = null;
      isCustomSimulating = false;
    });
  }

  void _showSimulationMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.secondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Simulations de Jeu", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.fast_forward_rounded, color: Colors.orange),
              title: const Text("Contre-attaque Rapide", style: TextStyle(color: Colors.white)),
              subtitle: const Text("Récupération basse, projection rapide vers l'avant", style: TextStyle(color: Colors.white54, fontSize: 12)),
              onTap: () {
                Navigator.pop(context);
                _runCounterAttackSimulation();
              },
            ),
            ListTile(
              leading: const Icon(Icons.shield_rounded, color: Colors.blueAccent),
              title: const Text("Repli Défensif", style: TextStyle(color: Colors.white)),
              subtitle: const Text("Perte de balle haut, retour agressif en bloc", style: TextStyle(color: Colors.white54, fontSize: 12)),
              onTap: () {
                Navigator.pop(context);
                _runDefensiveFallbackSimulation();
              },
            ),
            ListTile(
              leading: const Icon(Icons.timeline_rounded, color: Colors.greenAccent),
              title: const Text("Attaque Placée", style: TextStyle(color: Colors.white)),
              subtitle: const Text("Circulation de balle, décalage sur les ailes", style: TextStyle(color: Colors.white54, fontSize: 12)),
              onTap: () {
                Navigator.pop(context);
                _runBuildUpSimulation();
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _runCounterAttackSimulation() async {
    if (isSimulating) return;
    setState(() => isSimulating = true);

    final originalBall = ballPosition;
    final base = _baseSlots;

    // Step 1: Deep defensive block + ball recovery
    setState(() {
      simulationSlots = base.map((pos) => Offset(pos.dx, (pos.dy + 0.15).clamp(0.05, 0.95))).toList();
      ballPosition = const Offset(0.5, 0.85); // Near our penalty box
    });
    
    await Future.delayed(const Duration(milliseconds: 1200));

    // Step 2: Quick transition
    if (!mounted) return;
    setState(() {
      simulationSlots = List.from(simulationSlots!);
      for (int i = 0; i < simulationSlots!.length; i++) {
        final pos = simulationSlots![i];
        if (pos.dy < 0.6) {
          simulationSlots![i] = Offset(pos.dx, (pos.dy - 0.35).clamp(0.05, 0.95));
        } else {
          simulationSlots![i] = Offset(pos.dx, (pos.dy - 0.15).clamp(0.05, 0.95));
        }
      }
      ballPosition = const Offset(0.8, 0.35); // Ball to right winger
    });

    await Future.delayed(const Duration(milliseconds: 1200));

    // Step 3: Box entry
    if (!mounted) return;
    setState(() {
      simulationSlots = List.from(simulationSlots!);
      for (int i = 0; i < simulationSlots!.length; i++) {
        final pos = simulationSlots![i];
        if (pos.dy < 0.35 && pos.dx > 0.3 && pos.dx < 0.7) {
          simulationSlots![i] = const Offset(0.5, 0.1); // Striker in box
        } else if (pos.dy < 0.4) {
          simulationSlots![i] = Offset(pos.dx, (pos.dy - 0.1).clamp(0.05, 0.95)); // Support
        }
      }
      ballPosition = const Offset(0.5, 0.12); // Cross to striker
    });

    await Future.delayed(const Duration(milliseconds: 1500));

    // End Simulation
    if (!mounted) return;
    setState(() {
      simulationSlots = null;
      ballPosition = originalBall;
      isSimulating = false;
    });
  }

  Future<void> _runDefensiveFallbackSimulation() async {
    if (isSimulating) return;
    setState(() => isSimulating = true);

    final originalBall = ballPosition;
    final base = _baseSlots;

    // Step 1: High attacking position (ball lost)
    setState(() {
      simulationSlots = base.map((pos) => Offset(pos.dx, (pos.dy - 0.2).clamp(0.05, 0.95))).toList();
      ballPosition = const Offset(0.5, 0.05); // High up the pitch
    });
    
    await Future.delayed(const Duration(milliseconds: 1200));

    // Step 2: Opponent counters, team sprints back
    if (!mounted) return;
    setState(() {
      simulationSlots = List.from(simulationSlots!);
      for (int i = 0; i < simulationSlots!.length; i++) {
        final pos = simulationSlots![i];
        simulationSlots![i] = Offset(pos.dx, (pos.dy + 0.3).clamp(0.05, 0.95));
      }
      ballPosition = const Offset(0.5, 0.5); // Opponent plays past midfield
    });

    await Future.delayed(const Duration(milliseconds: 1200));

    // Step 3: Form the block
    if (!mounted) return;
    setState(() {
      simulationSlots = List.from(simulationSlots!);
      for (int i = 0; i < simulationSlots!.length; i++) {
        final pos = simulationSlots![i];
        if (pos.dy > 0.5) {
          double newX = pos.dx + (0.5 - pos.dx) * 0.2; // Move toward center
          simulationSlots![i] = Offset(newX, (pos.dy + 0.15).clamp(0.05, 0.95));
        }
      }
      ballPosition = const Offset(0.3, 0.7); // Opponent attacking final third
    });

    await Future.delayed(const Duration(milliseconds: 1500));

    // End Simulation
    if (!mounted) return;
    setState(() {
      simulationSlots = null;
      ballPosition = originalBall;
      isSimulating = false;
    });
  }

  Future<void> _runBuildUpSimulation() async {
    if (isSimulating) return;
    setState(() => isSimulating = true);

    final originalBall = ballPosition;
    final base = _baseSlots;

    // Step 1: Start with GK/CB
    setState(() {
      simulationSlots = List.from(base);
      ballPosition = const Offset(0.5, 0.85); // GK/CB area
    });
    
    await Future.delayed(const Duration(milliseconds: 1000));

    // Step 2: Pass to Midfielder
    if (!mounted) return;
    setState(() {
      ballPosition = const Offset(0.3, 0.5); // Left/Center Mid
    });

    await Future.delayed(const Duration(milliseconds: 1000));

    // Step 3: Switch play to Right Winger
    if (!mounted) return;
    setState(() {
      simulationSlots = List.from(simulationSlots!);
      for (int i = 0; i < simulationSlots!.length; i++) {
        final pos = simulationSlots![i];
        if (pos.dx > 0.7 && pos.dy < 0.5) {
          simulationSlots![i] = const Offset(0.85, 0.15); // Sprint down wing
        } else if (pos.dy < 0.4 && pos.dx < 0.7) {
          simulationSlots![i] = Offset(pos.dx, (pos.dy - 0.1).clamp(0.05, 0.95)); // Others push
        }
      }
      ballPosition = const Offset(0.85, 0.2); // Ball to right winger
    });

    await Future.delayed(const Duration(milliseconds: 1500));

    // End Simulation
    if (!mounted) return;
    setState(() {
      simulationSlots = null;
      ballPosition = originalBall;
      isSimulating = false;
    });
  }

  void _showTeamInstructionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.secondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Consignes Collectives", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              const Text("Mentalité", style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _instructionOption(
                    title: "Défensif", 
                    icon: Icons.shield_rounded, 
                    isSelected: teamMentality == TeamMentality.defensive, 
                    onTap: () {
                      setState(() => teamMentality = TeamMentality.defensive);
                      setModalState(() {});
                      _saveMatchState();
                    }
                  ),
                  _instructionOption(
                    title: "Équilibré", 
                    icon: Icons.balance_rounded, 
                    isSelected: teamMentality == TeamMentality.balanced, 
                    onTap: () {
                      setState(() => teamMentality = TeamMentality.balanced);
                      setModalState(() {});
                      _saveMatchState();
                    }
                  ),
                  _instructionOption(
                    title: "Offensif", 
                    icon: Icons.sports_kabaddi_rounded, 
                    isSelected: teamMentality == TeamMentality.offensive, 
                    onTap: () {
                      setState(() => teamMentality = TeamMentality.offensive);
                      setModalState(() {});
                      _saveMatchState();
                    }
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text("Focus Offensif", style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _instructionOption(
                    title: "Gauche", 
                    icon: Icons.arrow_back_rounded, 
                    isSelected: playFocus == PlayFocus.left, 
                    onTap: () {
                      setState(() => playFocus = PlayFocus.left);
                      setModalState(() {});
                      _saveMatchState();
                    }
                  ),
                  _instructionOption(
                    title: "Mixte", 
                    icon: Icons.all_out_rounded, 
                    isSelected: playFocus == PlayFocus.mixed, 
                    onTap: () {
                      setState(() => playFocus = PlayFocus.mixed);
                      setModalState(() {});
                      _saveMatchState();
                    }
                  ),
                  _instructionOption(
                    title: "Axe", 
                    icon: Icons.vertical_align_center_rounded, 
                    isSelected: playFocus == PlayFocus.center, 
                    onTap: () {
                      setState(() => playFocus = PlayFocus.center);
                      setModalState(() {});
                      _saveMatchState();
                    }
                  ),
                  _instructionOption(
                    title: "Droite", 
                    icon: Icons.arrow_forward_rounded, 
                    isSelected: playFocus == PlayFocus.right, 
                    onTap: () {
                      setState(() => playFocus = PlayFocus.right);
                      setModalState(() {});
                      _saveMatchState();
                    }
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _instructionOption({required String title, required IconData icon, required bool isSelected, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : Colors.white10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppColors.accentLight : Colors.transparent),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.white70, size: 24),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontSize: 10, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      ),
    );
  }

  void _showPitchPatternMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.secondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Format du Terrain", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: PitchPattern.values.map((p) => _patternOption(p)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _patternOption(PitchPattern p) {
    bool isSelected = currentPattern == p;
    IconData icon;
    String label;
    
    switch (p) {
      case PitchPattern.plain: icon = Icons.square_outlined; label = "Uni"; break;
      case PitchPattern.lines: icon = Icons.reorder_rounded; label = "Lignes"; break;
      case PitchPattern.circles: icon = Icons.blur_circular_rounded; label = "Cercles"; break;
      case PitchPattern.checkered: icon = Icons.grid_on_rounded; label = "Damiers"; break;
    }

    return InkWell(
      onTap: () {
        setState(() => currentPattern = p);
        _saveMatchState();
        Navigator.pop(context);
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.accent : Colors.white10,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: isSelected ? Colors.white : Colors.white54),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ],
      ),
    );
  }

  void _showFormationMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.secondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Choisir une Formation", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Flexible(
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: _formations.keys.map((name) => _formationCard(name)).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formationCard(String name) {
    bool isSelected = currentFormation == name;
    return InkWell(
      onTap: () {
        setState(() {
          if (currentFormation == name) {
            // Reset to original if clicked again while already selected
            customFormations[name] = List.from(_formations[name]!);
          } else {
            currentFormation = name;
          }
        });
        _saveMatchState();
        Navigator.pop(context);
      },
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent.withOpacity(0.2) : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.accent : Colors.white10,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.grid_3x3_rounded, color: isSelected ? AppColors.accent : Colors.white54),
            const SizedBox(height: 4),
            Text(
              name,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideFab({required IconData icon, required Color color, required VoidCallback onPressed, required String heroTag}) {
    return FloatingActionButton.small(
      heroTag: heroTag,
      onPressed: onPressed,
      backgroundColor: color,
      child: Icon(icon, color: color == Colors.white ? AppColors.primary : Colors.white),
    );
  }

  /// Applies mentality (Y shift) and play-focus (X shift) to each slot position.
  /// GK (index 0) is never moved.
  List<Offset> _applyInstructionEffect(List<Offset> baseSlots) {
    // --- Mentality Y offset ---
    double yShift = 0.0;
    if (teamMentality == TeamMentality.offensive) yShift = -0.10; // push forward
    if (teamMentality == TeamMentality.defensive)  yShift =  0.10; // pull back

    // --- Play-focus X offset ---
    double xShift = 0.0;
    if (playFocus == PlayFocus.left)   xShift = -0.08;
    if (playFocus == PlayFocus.right)  xShift =  0.08;
    // center: compress toward x=0.5

    return List.generate(baseSlots.length, (i) {
      final base = baseSlots[i];
      if (i == 0) return base; // GK stays put

      double newX = base.dx + xShift;
      double newY = base.dy + yShift;

      // For "center" focus, pull x toward 0.5
      if (playFocus == PlayFocus.center) {
        newX = base.dx + (0.5 - base.dx) * 0.35;
      }

      return Offset(
        newX.clamp(0.05, 0.95),
        newY.clamp(0.05, 0.95),
      );
    });
  }

  Map<String, Offset> _getPositionsForSave() {
    Map<String, Offset> posMap = {};
    slotOccupants.forEach((index, playerId) {
      if (playerId != null && index < _currentSlots.length) {
        posMap[playerId] = _currentSlots[index];
      }
    });
    return posMap;
  }

  void _showSaveMatchDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.secondary,
        title: const Text("Enregistrer le Match", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: "Nom de l'adversaire",
            labelStyle: TextStyle(color: Colors.white70),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          ElevatedButton(
            onPressed: () {
              final opponent = controller.text.trim();
              if (opponent.isNotEmpty) {
                Navigator.pop(context);
                _saveMatchToFirestore(opponent);
              }
            },
            child: const Text("Enregistrer"),
          ),
        ],
      ),
    );
  }

  Future<void> _saveMatchToFirestore(String opponentName) async {
    try {
      final List<LineupEntry> lineup = [];
      
      slotOccupants.forEach((index, playerId) {
        if (playerId != null && index < _currentSlots.length) {
          final pos = _currentSlots[index];
          final player = widget.teamPlayers.firstWhere((p) => p.id == playerId);
          
            lineup.add(LineupEntry(
              playerId: playerId,
              positionName: player.position,
              coordinateX: pos.dx,
              coordinateY: pos.dy,
            ));
        }
      });

      final match = MatchModel(
        id: '',
        opponentName: opponentName,
        date: DateTime.now(),
        location: "Stade Domicile",
        formation: currentFormation,
        score: const MatchScore(team: 0, opponent: 0),
        lineup: lineup,
      );

      await _db.saveMatch(match);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Match contre $opponentName enregistré !")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur lors de l'enregistrement : $e")),
        );
      }
    }
  }


  Widget _buildPitchLines(double w, double h) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2)),
        child: Stack(
          children: [
            // Grass Pattern Background
            Positioned.fill(
              child: CustomPaint(
                painter: PitchPatternPainter(pattern: currentPattern),
              ),
            ),
            Center(child: Container(height: 2, color: Colors.white24, width: w)),
            Center(child: Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white24, width: 2)))),
            Align(alignment: Alignment.topCenter, child: Container(width: w * 0.5, height: 60, decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2)))),
            Align(alignment: Alignment.bottomCenter, child: Container(width: w * 0.5, height: 60, decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2)))),
            
            // Corner Arcs
            Positioned(top: -2, left: -2, child: Container(width: 15, height: 15, decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2), borderRadius: const BorderRadius.only(bottomRight: Radius.circular(15))))),
            Positioned(top: -2, right: -2, child: Container(width: 15, height: 15, decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2), borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(15))))),
            Positioned(bottom: -2, left: -2, child: Container(width: 15, height: 15, decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2), borderRadius: const BorderRadius.only(topRight: Radius.circular(15))))),
            Positioned(bottom: -2, right: -2, child: Container(width: 15, height: 15, decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2), borderRadius: const BorderRadius.only(topLeft: Radius.circular(15))))),
            
            // Team Instructions Visual Overlay
            if (teamMentality == TeamMentality.offensive)
              Positioned(top: 20, left: w/2 - 40, child: Row(children: const [Icon(Icons.keyboard_double_arrow_up, color: Colors.white24), Text("OFFENSIF", style: TextStyle(color: Colors.white24, fontWeight: FontWeight.bold))])),
            if (teamMentality == TeamMentality.defensive)
              Positioned(bottom: 20, left: w/2 - 45, child: Row(children: const [Icon(Icons.keyboard_double_arrow_down, color: Colors.white24), Text("DÉFENSIF", style: TextStyle(color: Colors.white24, fontWeight: FontWeight.bold))])),
            
            if (playFocus == PlayFocus.left)
              Positioned(left: 10, top: h/2 - 10, child: const RotatedBox(quarterTurns: 3, child: Icon(Icons.keyboard_double_arrow_up, color: Colors.white24, size: 40))),
            if (playFocus == PlayFocus.right)
              Positioned(right: 10, top: h/2 - 10, child: const RotatedBox(quarterTurns: 1, child: Icon(Icons.keyboard_double_arrow_up, color: Colors.white24, size: 40))),
            if (playFocus == PlayFocus.center)
              Center(child: Container(width: 60, height: h * 0.8, decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), border: Border.symmetric(horizontal: BorderSide.none, vertical: BorderSide(color: Colors.white10))))),
          ],
        ),
      ),
    );
  }
}

class PitchPatternPainter extends CustomPainter {
  final PitchPattern pattern;

  PitchPatternPainter({required this.pattern});

  @override
  void paint(Canvas canvas, Size size) {
    final darkGreen = AppColors.pitchGreen;
    final lightGreen = Color.lerp(darkGreen, const Color(0xFFADFF2F), 0.15)!; // GreenYellow touch
    
    final paint = Paint()..style = PaintingStyle.fill;

    switch (pattern) {
      case PitchPattern.plain:
        // Already handled by container background
        break;
      case PitchPattern.lines:
        const stripes = 10;
        final stripeHeight = size.height / stripes;
        for (int i = 0; i < stripes; i++) {
          paint.color = i % 2 == 0 ? darkGreen : lightGreen;
          canvas.drawRect(Rect.fromLTWH(0, i * stripeHeight, size.width, stripeHeight), paint);
        }
        break;
      case PitchPattern.circles:
        final center = Offset(size.width / 2, size.height / 2);
        const circleCount = 6;
        final maxRadius = size.height * 0.8;
        final step = maxRadius / circleCount;
        
        // Draw background
        paint.color = darkGreen;
        canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
        
        for (int i = circleCount; i > 0; i--) {
          paint.color = i % 2 == 0 ? lightGreen : darkGreen;
          canvas.drawCircle(center, i * step, paint);
        }
        break;
      case PitchPattern.checkered:
        const rows = 10;
        const cols = 6;
        final cellW = size.width / cols;
        final cellH = size.height / rows;
        
        for (int r = 0; r < rows; r++) {
          for (int c = 0; c < cols; c++) {
            paint.color = (r + c) % 2 == 0 ? darkGreen : lightGreen;
            canvas.drawRect(Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH), paint);
          }
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant PitchPatternPainter oldDelegate) => oldDelegate.pattern != pattern;
}

class DrawingPainter extends CustomPainter {
  final List<List<Offset>> paths;
  final List<Offset> currentPath;

  DrawingPainter({required this.paths, required this.currentPath});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.yellowAccent..strokeWidth = 3.0..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;

    for (final path in paths) {
      if (path.length < 2) continue;
      final p = Path()..moveTo(path[0].dx, path[0].dy);
      for (int i = 1; i < path.length; i++) {
        p.lineTo(path[i].dx, path[i].dy);
      }
      canvas.drawPath(p, paint);
    }

    if (currentPath.length >= 2) {
      final p = Path()..moveTo(currentPath[0].dx, currentPath[0].dy);
      for (int i = 1; i < currentPath.length; i++) {
        p.lineTo(currentPath[i].dx, currentPath[i].dy);
      }
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant DrawingPainter oldDelegate) => true;
}

class PathPainter extends CustomPainter {
  final List<List<Offset>> paths;
  final List<Offset> currentPath;
  final Size pitchSize;

  PathPainter({required this.paths, required this.currentPath, required this.pitchSize});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.cyanAccent
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    void drawPathWithArrow(List<Offset> relPath) {
      if (relPath.length < 2) return;
      final p = Path()..moveTo(relPath[0].dx * pitchSize.width, relPath[0].dy * pitchSize.height);
      for (int i = 1; i < relPath.length; i++) {
        p.lineTo(relPath[i].dx * pitchSize.width, relPath[i].dy * pitchSize.height);
      }
      canvas.drawPath(p, paint);
      
      final last = relPath.last;
      final prev = relPath[relPath.length - 2];
      final dx = last.dx * pitchSize.width - prev.dx * pitchSize.width;
      final dy = last.dy * pitchSize.height - prev.dy * pitchSize.height;
      if (dx == 0 && dy == 0) return;
      
      final angle = math.atan2(dy, dx);
      final p1 = Offset(
        last.dx * pitchSize.width - 15 * math.cos(angle - math.pi / 6),
        last.dy * pitchSize.height - 15 * math.sin(angle - math.pi / 6),
      );
      final p2 = Offset(
        last.dx * pitchSize.width - 15 * math.cos(angle + math.pi / 6),
        last.dy * pitchSize.height - 15 * math.sin(angle + math.pi / 6),
      );
      final arrowPath = Path()
        ..moveTo(last.dx * pitchSize.width, last.dy * pitchSize.height)
        ..lineTo(p1.dx, p1.dy)
        ..moveTo(last.dx * pitchSize.width, last.dy * pitchSize.height)
        ..lineTo(p2.dx, p2.dy);
      canvas.drawPath(arrowPath, paint);
    }

    for (final path in paths) {
      drawPathWithArrow(path);
    }
    if (currentPath.isNotEmpty) {
      drawPathWithArrow(currentPath);
    }
  }

  @override
  bool shouldRepaint(covariant PathPainter oldDelegate) => true;
}


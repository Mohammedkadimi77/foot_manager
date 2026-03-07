import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:screenshot/screenshot.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/models/player_model.dart';
import '../../../data/models/match_event_model.dart';
import '../../../core/constants/colors.dart';
import 'package:intl/intl.dart';
import '../../widgets/tactical_player_icon.dart';
import '../../widgets/drag_drop/flexible_draggable.dart';
import '../../widgets/drag_drop/flexible_drag_target.dart';
import '../../../data/services/database_service.dart';
import '../../widgets/premium_button.dart';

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
  Map<String, List<Offset>> customFormations = {};

  List<Offset> get _currentSlots => customFormations[currentFormation] ?? _formations[currentFormation]!;

  // Map slot index to player ID (null if empty)
  Map<int, String?> slotOccupants = {};
  
  // Persistence Keys
  static const String _keyBenchedIds = "match_benched_ids";
  static const String _keyFormation = "match_formation";
  static const String _keyCustomFormations = "match_custom_formations";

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

  Future<void> _loadMatchState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      final savedBenched = prefs.getStringList(_keyBenchedIds) ?? [];
      benchedPlayerIds = savedBenched.toSet();
      currentFormation = prefs.getString(_keyFormation) ?? "4-3-3";
      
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
          PremiumButton(
            text: "SAUVEGARDER",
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
                      return Screenshot(
                        controller: _screenshotController,
                        child: Stack(
                          children: [
                            _buildPitchLines(constraints.maxWidth, constraints.maxHeight - 100),
                            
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
                            

                            // Tactical Slots Rendering
                            ...List.generate(_currentSlots.length, (index) {
                              final pos = _currentSlots[index];
                              final playerId = slotOccupants[index];
                              final player = playerId != null 
                                ? widget.teamPlayers.firstWhere((p) => p.id == playerId, orElse: () => widget.teamPlayers.first) 
                                : null;
                              
                              return _buildTacticalSlot(index, pos, player, constraints);
                            }),
                          ],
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
    final pitchHeight = constraints.maxHeight - 100;
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOutCubic,
      left: pos.dx * constraints.maxWidth - 25,
      top: pos.dy * pitchHeight - 25,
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
      height: 100,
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

  Widget _buildSideActions() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        _sideFab(
          icon: isMoveMode ? Icons.check_circle_outline : Icons.open_with_rounded,
          color: isMoveMode ? Colors.greenAccent : Colors.white,
          onPressed: () => setState(() => isMoveMode = !isMoveMode),
          heroTag: "move",
        ),
        const SizedBox(height: 12),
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
          icon: Icons.grid_view_rounded,
          color: AppColors.accent,
          onPressed: _showFormationMenu,
          heroTag: "formation",
        ),
      ],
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
          currentFormation = name;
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

  Map<String, Offset> _getPositionsForSave() {
    Map<String, Offset> posMap = {};
    slotOccupants.forEach((index, playerId) {
      if (playerId != null && index < _currentSlots.length) {
        posMap[playerId] = _currentSlots[index];
      }
    });
    return posMap;
  }


  Widget _buildPitchLines(double w, double h) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2)),
        child: Stack(
          children: [
            Center(child: Container(height: 2, color: Colors.white24, width: w)),
            Center(child: Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white24, width: 2)))),
            Align(alignment: Alignment.topCenter, child: Container(width: w * 0.5, height: 60, decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2)))),
            Align(alignment: Alignment.bottomCenter, child: Container(width: w * 0.5, height: 60, decoration: BoxDecoration(border: Border.all(color: Colors.white24, width: 2)))),
          ],
        ),
      ),
    );
  }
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

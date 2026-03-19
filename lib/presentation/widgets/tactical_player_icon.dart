import 'package:flutter/material.dart';
import '../../data/models/player_model.dart';

class TacticalPlayerIcon extends StatelessWidget {
  final Player player;
  final Offset position;

  const TacticalPlayerIcon({super.key, required this.player, required this.position});

  static Color _positionColor(String pos) {
    final p = pos.toUpperCase();
    if (p == 'GB' || p == 'GK' || p.startsWith('G')) return const Color(0xFFF59E0B); // jaune GK
    if (p == 'DC' || p == 'LB' || p == 'RB' || p == 'CB' || p.contains('DEF')) return const Color(0xFF3B82F6); // bleu DEF
    if (p == 'MC' || p == 'MG' || p == 'MD' || p.contains('MID') || p.contains('CM') || p.contains('CDM') || p.contains('CAM')) return const Color(0xFF10B981); // vert MID
    if (p == 'AT' || p == 'BU' || p.contains('ST') || p.contains('LW') || p.contains('RW') || p.contains('FWD')) return const Color(0xFFEF4444); // rouge ATT
    return const Color(0xFF8B5CF6);
  }

  @override
  Widget build(BuildContext context) {
    final color = _positionColor(player.position);
    final shortName = player.name.split(' ').last;
    final displayName = shortName.length > 9 ? '${shortName.substring(0, 8)}.' : shortName;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Cercle principal ──────────────────────────────────────────────────
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.6),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Center(
            child: Text(
              player.number > 0 ? player.number.toString() : '-',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),

        const SizedBox(height: 4),

        // ── Infos du joueur (Poste + Nom) ──────────────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                player.position,
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                displayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
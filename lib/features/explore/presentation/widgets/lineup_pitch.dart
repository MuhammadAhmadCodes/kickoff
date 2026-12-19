import 'package:flutter/material.dart';

import '../../../../core/widgets/pressable.dart';
import '../../domain/player.dart';
import '../../domain/squad.dart';

/// A football pitch with a team's eleven standing where the formation puts
/// them. Tapping a player calls [onPlayerTap].
class LineupPitch extends StatelessWidget {
  const LineupPitch({
    super.key,
    required this.squad,
    required this.onPlayerTap,
  });

  final Squad squad;
  final ValueChanged<Player> onPlayerTap;

  @override
  Widget build(BuildContext context) {
    final spots = squad.formation.spots;
    final widest = squad.formation.lines.fold<int>(1, (a, b) => b > a ? b : a);
    final teamColor = Color(squad.team.colorValue);
    return AspectRatio(
      aspectRatio: 0.74,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final slot = w / (widest + 1);
            final dotWidth = slot.clamp(40.0, 58.0).toDouble();
            return Stack(
              children: <Widget>[
                const Positioned.fill(
                  child: CustomPaint(painter: _PitchPainter()),
                ),
                for (
                  var i = 0;
                  i < spots.length && i < squad.players.length;
                  i++
                )
                  Positioned(
                    left: spots[i].x * w - dotWidth / 2,
                    top: spots[i].y * h - 18,
                    width: dotWidth,
                    child: _PlayerDot(
                      player: squad.players[i],
                      color: teamColor,
                      onTap: () => onPlayerTap(squad.players[i]),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlayerDot extends StatelessWidget {
  const _PlayerDot({
    required this.player,
    required this.color,
    required this.onTap,
  });

  final Player player;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isStar = player.number == 10;
    return Semantics(
      button: true,
      label:
          '${player.name}, number ${player.number}, ${player.position.label}',
      child: ExcludeSemantics(
        child: Pressable(
          onTap: onTap,
          scale: 0.9,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isStar ? const Color(0xFFB4EB52) : color,
                  border: Border.all(
                    color: isStar ? Colors.white : Colors.white70,
                    width: isStar ? 2.5 : 1.5,
                  ),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  '${player.number}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: isStar ? const Color(0xFF132207) : Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                player.lastName.isEmpty ? player.firstName : player.lastName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10.5,
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                  shadows: <Shadow>[
                    Shadow(color: Color(0xAA000000), blurRadius: 3),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PitchPainter extends CustomPainter {
  const _PitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Mown stripes.
    const stripes = 8;
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, h * i / stripes, w, h / stripes + 1),
        Paint()
          ..color = i.isEven
              ? const Color(0xFF1F5E36)
              : const Color(0xFF246B3D),
      );
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: 0.38);
    const inset = 10.0;
    canvas.drawRect(Rect.fromLTRB(inset, inset, w - inset, h - inset), line);
    canvas.drawLine(Offset(inset, h / 2), Offset(w - inset, h / 2), line);
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.12, line);
    canvas.drawCircle(
      Offset(w / 2, h / 2),
      3,
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );
    // Penalty and six-yard boxes at both ends.
    final boxW = w * 0.56;
    final boxH = h * 0.15;
    final smallW = w * 0.26;
    final smallH = h * 0.055;
    canvas.drawRect(Rect.fromLTWH((w - boxW) / 2, inset, boxW, boxH), line);
    canvas.drawRect(
      Rect.fromLTWH((w - smallW) / 2, inset, smallW, smallH),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH((w - boxW) / 2, h - inset - boxH, boxW, boxH),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH((w - smallW) / 2, h - inset - smallH, smallW, smallH),
      line,
    );
  }

  @override
  bool shouldRepaint(_PitchPainter old) => false;
}

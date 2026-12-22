import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import '../models/game_catalog.dart';

class GameIconBadge extends StatelessWidget {
  final GameInfo game;
  final double size;

  const GameIconBadge({
    super.key,
    required this.game,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            game.accent.withValues(alpha: 0.28),
            game.accent.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: game.accent.withValues(alpha: 0.45),
          width: 1.0,
        ),
      ),
      child: CustomPaint(
        painter: _GameGlyphPainter(game.id, game.accent),
      ),
    );
  }
}

class _GameGlyphPainter extends CustomPainter {
  final String id;
  final Color accent;

  _GameGlyphPainter(this.id, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    final stroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;

    switch (id) {
      case 'impostor':
        // Visor mask + suspicious glint
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: w * 0.56, height: h * 0.36),
            Radius.circular(w * 0.18),
          ),
          stroke,
        );
        canvas.drawCircle(Offset(cx - w * 0.11, cy), w * 0.045, fill);
        canvas.drawCircle(Offset(cx + w * 0.11, cy), w * 0.045, fill);
        break;

      case 'werewolf':
        // Wolf ears + snout silhouette + crescent moon glint
        final wolf = Path()
          ..moveTo(w * 0.24, h * 0.56)
          ..lineTo(w * 0.30, h * 0.24)
          ..lineTo(w * 0.44, h * 0.40)
          ..lineTo(w * 0.56, h * 0.40)
          ..lineTo(w * 0.70, h * 0.24)
          ..lineTo(w * 0.76, h * 0.56)
          ..lineTo(cx, h * 0.78)
          ..close();
        canvas.drawPath(wolf, stroke);
        canvas.drawCircle(Offset(cx - w * 0.11, cy + h * 0.02), w * 0.045, fill);
        canvas.drawCircle(Offset(cx + w * 0.11, cy + h * 0.02), w * 0.045, fill);
        break;

      case 'spy':
        // Magnifying glass + keyhole dot
        canvas.drawCircle(Offset(cx - w * 0.05, cy - h * 0.05), w * 0.20, stroke);
        canvas.drawLine(
          Offset(cx + w * 0.10, cy + h * 0.10),
          Offset(cx + w * 0.26, cy + h * 0.26),
          stroke,
        );
        canvas.drawCircle(Offset(cx - w * 0.05, cy - h * 0.05), w * 0.05, fill);
        break;

      case 'murder':
        // Dagger blade + crossguard
        final blade = Path()
          ..moveTo(w * 0.72, h * 0.24)
          ..lineTo(w * 0.42, h * 0.54)
          ..lineTo(w * 0.46, h * 0.58)
          ..lineTo(w * 0.76, h * 0.28)
          ..close();
        canvas.drawPath(blade, fill);
        canvas.drawLine(Offset(w * 0.32, h * 0.46), Offset(w * 0.54, h * 0.68), stroke);
        canvas.drawLine(Offset(w * 0.26, h * 0.74), Offset(w * 0.42, h * 0.58), stroke);
        break;

      case 'fake_it':
        // Overlapping twin cards (one dashed/offset)
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.24, h * 0.22, w * 0.34, h * 0.44),
            Radius.circular(w * 0.07),
          ),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.42, h * 0.34, w * 0.34, h * 0.44),
            Radius.circular(w * 0.07),
          ),
          fill..color = accent.withValues(alpha: 0.35),
        );
        break;

      case 'fact_impostor':
        // Exclamation inside hexagon/diamond
        final d = Path()
          ..moveTo(cx, h * 0.20)
          ..lineTo(w * 0.80, cy)
          ..lineTo(cx, h * 0.80)
          ..lineTo(w * 0.20, cy)
          ..close();
        canvas.drawPath(d, stroke);
        canvas.drawLine(Offset(cx, h * 0.37), Offset(cx, h * 0.52), stroke);
        canvas.drawCircle(Offset(cx, h * 0.62), w * 0.04, fill);
        break;

      case 'hot_bomb':
        // Bomb sphere + fuse spark
        canvas.drawCircle(Offset(cx - w * 0.04, cy + h * 0.06), w * 0.22, stroke);
        canvas.drawLine(
          Offset(cx + w * 0.10, cy - h * 0.10),
          Offset(cx + w * 0.22, cy - h * 0.24),
          stroke,
        );
        canvas.drawCircle(Offset(cx + w * 0.24, cy - h * 0.26), w * 0.055, fill);
        break;

      case 'hot_bomb_duel':
        // Lightning bolt split
        final bolt = Path()
          ..moveTo(cx + w * 0.06, h * 0.20)
          ..lineTo(cx - w * 0.14, cy + h * 0.02)
          ..lineTo(cx + w * 0.02, cy + h * 0.02)
          ..lineTo(cx - w * 0.06, h * 0.80)
          ..lineTo(cx + w * 0.16, cy - h * 0.02)
          ..lineTo(cx, cy - h * 0.02)
          ..close();
        canvas.drawPath(bolt, fill);
        break;

      case 'truth_or_dare':
        // Flame / Sparkle
        final flame = Path()
          ..moveTo(cx, h * 0.20)
          ..quadraticBezierTo(w * 0.78, h * 0.45, cx, h * 0.80)
          ..quadraticBezierTo(w * 0.22, h * 0.45, cx, h * 0.20);
        canvas.drawPath(flame, stroke);
        canvas.drawCircle(Offset(cx, cy + h * 0.08), w * 0.07, fill);
        break;

      case 'never_have_i_ever':
        // 5-dot hand / fingers arc
        for (var i = -2; i <= 2; i++) {
          final x = cx + i * w * 0.11;
          final y = cy - (2 - i.abs()) * h * 0.06;
          canvas.drawCircle(Offset(x, y), w * 0.045, fill);
        }
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, cy + h * 0.12), width: w * 0.44, height: h * 0.22),
          0,
          math.pi,
          false,
          stroke,
        );
        break;

      case 'most_likely':
        // Crown
        final crown = Path()
          ..moveTo(w * 0.22, h * 0.68)
          ..lineTo(w * 0.22, h * 0.34)
          ..lineTo(w * 0.38, h * 0.50)
          ..lineTo(cx, h * 0.28)
          ..lineTo(w * 0.62, h * 0.50)
          ..lineTo(w * 0.78, h * 0.34)
          ..lineTo(w * 0.78, h * 0.68)
          ..close();
        canvas.drawPath(crown, stroke);
        break;

      case 'would_you_rather':
        // Split arrows left/right
        canvas.drawLine(Offset(w * 0.22, cy - h * 0.10), Offset(w * 0.78, cy - h * 0.10), stroke);
        canvas.drawLine(Offset(w * 0.66, cy - h * 0.20), Offset(w * 0.78, cy - h * 0.10), stroke);
        canvas.drawLine(Offset(w * 0.22, cy + h * 0.10), Offset(w * 0.78, cy + h * 0.10), stroke);
        canvas.drawLine(Offset(w * 0.34, cy + h * 0.20), Offset(w * 0.22, cy + h * 0.10), stroke);
        break;

      case 'letterburg':
        // Bold geometric 'A'
        final a = Path()
          ..moveTo(cx, h * 0.24)
          ..lineTo(w * 0.26, h * 0.76)
          ..moveTo(cx, h * 0.24)
          ..lineTo(w * 0.74, h * 0.76)
          ..moveTo(w * 0.34, h * 0.58)
          ..lineTo(w * 0.66, h * 0.58);
        canvas.drawPath(a, stroke);
        break;

      case 'twenty_challenge':
        // Dollar coin
        canvas.drawCircle(Offset(cx, cy), w * 0.27, stroke);
        canvas.drawLine(Offset(cx, h * 0.30), Offset(cx, h * 0.70), stroke);
        canvas.drawCircle(Offset(cx, cy), w * 0.08, fill);
        break;

      case 'share_or_shot':
        // Cup / chalice
        final cup = Path()
          ..moveTo(w * 0.30, h * 0.28)
          ..lineTo(w * 0.70, h * 0.28)
          ..lineTo(w * 0.62, h * 0.68)
          ..lineTo(w * 0.38, h * 0.68)
          ..close();
        canvas.drawPath(cup, stroke);
        break;

      case 'touchdown':
        // Football oval + laces
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 0.56, height: h * 0.36),
          stroke,
        );
        canvas.drawLine(Offset(cx - w * 0.12, cy), Offset(cx + w * 0.12, cy), stroke);
        break;

      case 'secret_suitcase':
        // Briefcase
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy + h * 0.04), width: w * 0.56, height: h * 0.38),
            Radius.circular(w * 0.08),
          ),
          stroke,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, cy - h * 0.15), width: w * 0.24, height: h * 0.16),
          math.pi,
          math.pi,
          false,
          stroke,
        );
        break;

      case 'tilt_it':
        // Tilted phone silhouette
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(-0.35);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w * 0.32, height: h * 0.52),
            Radius.circular(w * 0.07),
          ),
          stroke,
        );
        canvas.restore();
        break;

      case 'charades':
        // Stage spotlight / mask
        canvas.drawCircle(Offset(cx - w * 0.10, cy - h * 0.06), w * 0.16, stroke);
        canvas.drawCircle(Offset(cx + w * 0.12, cy + h * 0.08), w * 0.16, stroke);
        break;

      case 'who_am_i':
        // Question mark
        final q = Path()
          ..addArc(
            Rect.fromCenter(center: Offset(cx, cy - h * 0.10), width: w * 0.28, height: h * 0.24),
            math.pi,
            math.pi * 1.45,
          )
          ..lineTo(cx, cy + h * 0.08);
        canvas.drawPath(q, stroke);
        canvas.drawCircle(Offset(cx, h * 0.72), w * 0.045, fill);
        break;

      case 'wrong_answers_only':
        // Bold X
        canvas.drawLine(Offset(w * 0.28, h * 0.28), Offset(w * 0.72, h * 0.72), stroke);
        canvas.drawLine(Offset(w * 0.72, h * 0.28), Offset(w * 0.28, h * 0.72), stroke);
        break;

      case 'ten_tangle':
        // 1-10 slider bar
        canvas.drawLine(Offset(w * 0.22, cy), Offset(w * 0.78, cy), stroke);
        canvas.drawCircle(Offset(w * 0.62, cy), w * 0.10, fill);
        break;

      case 'comedy_god':
        // Laughing mouth arc + eyes
        canvas.drawCircle(Offset(cx - w * 0.12, cy - h * 0.10), w * 0.045, fill);
        canvas.drawCircle(Offset(cx + w * 0.12, cy - h * 0.10), w * 0.045, fill);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, cy + h * 0.02), width: w * 0.44, height: h * 0.30),
          0,
          math.pi,
          false,
          stroke,
        );
        break;

      case 'fast_money':
        // Stopwatch
        canvas.drawCircle(Offset(cx, cy + h * 0.04), w * 0.25, stroke);
        canvas.drawLine(Offset(cx, cy + h * 0.04), Offset(cx + w * 0.12, cy - h * 0.06), stroke);
        canvas.drawLine(Offset(cx - w * 0.08, h * 0.20), Offset(cx + w * 0.08, h * 0.20), stroke);
        break;

      case 'go_big':
        // Upward chevron stack
        final up = Path()
          ..moveTo(w * 0.28, h * 0.62)
          ..lineTo(cx, h * 0.36)
          ..lineTo(w * 0.72, h * 0.62);
        canvas.drawPath(up, stroke);
        break;

      case 'fake_story':
        // Open book
        canvas.drawArc(
          Rect.fromLTWH(w * 0.20, h * 0.30, w * 0.30, h * 0.40),
          math.pi,
          math.pi,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromLTWH(w * 0.50, h * 0.30, w * 0.30, h * 0.40),
          math.pi,
          math.pi,
          false,
          stroke,
        );
        break;

      case 'mirror_mirror':
        // Split mirror line + 2 dots
        canvas.drawLine(Offset(cx, h * 0.22), Offset(cx, h * 0.78), stroke);
        canvas.drawCircle(Offset(cx - w * 0.18, cy), w * 0.07, fill);
        canvas.drawCircle(Offset(cx + w * 0.18, cy), w * 0.07, fill);
        break;

      case 'qupid':
        // Solid heart
        final heart = Path()
          ..moveTo(cx, h * 0.74)
          ..cubicTo(w * 0.14, h * 0.48, w * 0.26, h * 0.24, cx, h * 0.38)
          ..cubicTo(w * 0.74, h * 0.24, w * 0.86, h * 0.48, cx, h * 0.74);
        canvas.drawPath(heart, fill);
        break;

      case 'questions_for_love':
        // Two interlocking rings
        canvas.drawCircle(Offset(cx - w * 0.11, cy), w * 0.16, stroke);
        canvas.drawCircle(Offset(cx + w * 0.11, cy), w * 0.16, stroke);
        break;

      case 'a_or_b':
        // 2x2 grid
        for (final dx in [-0.14, 0.14]) {
          for (final dy in [-0.14, 0.14]) {
            canvas.drawCircle(Offset(cx + w * dx, cy + h * dy), w * 0.07, fill);
          }
        }
        break;

      case 'timer_impostor':
        // Stopwatch ring + impostor visor eyes inside
        canvas.drawLine(
            Offset(cx - w * 0.1, h * 0.19), Offset(cx + w * 0.1, h * 0.19), stroke);
        canvas.drawCircle(Offset(cx, cy + h * 0.04), w * 0.26, stroke);
        canvas.drawCircle(Offset(cx - w * 0.09, cy + h * 0.04), w * 0.045, fill);
        canvas.drawCircle(Offset(cx + w * 0.09, cy + h * 0.04), w * 0.045, fill);
        break;

      case 'reverse_singing':
        // 5 audio waveform bars
        final heights = [0.16, 0.32, 0.46, 0.30, 0.18];
        for (var i = 0; i < 5; i++) {
          final x = w * (0.24 + i * 0.13);
          final halfH = h * heights[i] * 0.5;
          canvas.drawLine(Offset(x, cy - halfH), Offset(x, cy + halfH), stroke);
        }
        break;

      case 'chosen_one':
        // 3-peak crown
        final crown = Path()
          ..moveTo(w * 0.22, h * 0.68)
          ..lineTo(w * 0.22, h * 0.36)
          ..lineTo(w * 0.38, h * 0.50)
          ..lineTo(cx, h * 0.28)
          ..lineTo(w * 0.62, h * 0.50)
          ..lineTo(w * 0.78, h * 0.36)
          ..lineTo(w * 0.78, h * 0.68)
          ..close();
        canvas.drawPath(crown, stroke);
        break;

      case 'on_a_scale':
        // Spectrum bar + dial knob
        canvas.drawLine(
            Offset(w * 0.2, cy), Offset(w * 0.8, cy), stroke);
        canvas.drawCircle(Offset(w * 0.62, cy), w * 0.11, fill);
        break;

      case 'party_mode':
        // 4-point sparkle + 2 confetti dots
        final spark = Path()
          ..moveTo(cx, h * 0.20)
          ..quadraticBezierTo(cx, cy, w * 0.80, cy)
          ..quadraticBezierTo(cx, cy, cx, h * 0.80)
          ..quadraticBezierTo(cx, cy, w * 0.20, cy)
          ..quadraticBezierTo(cx, cy, cx, h * 0.20);
        canvas.drawPath(spark, stroke);
        canvas.drawCircle(Offset(w * 0.28, h * 0.28), w * 0.05, fill);
        canvas.drawCircle(Offset(w * 0.74, h * 0.72), w * 0.05, fill);
        break;

      case 'torment_of_choice':
        // Split dilemma fork
        canvas.drawLine(Offset(cx, h * 0.76), Offset(cx, cy), stroke);
        canvas.drawLine(Offset(cx, cy), Offset(w * 0.26, h * 0.28), stroke);
        canvas.drawLine(Offset(cx, cy), Offset(w * 0.74, h * 0.28), stroke);
        canvas.drawCircle(Offset(w * 0.26, h * 0.28), w * 0.06, fill);
        canvas.drawCircle(Offset(w * 0.74, h * 0.28), w * 0.06, fill);
        break;

      case 'majority_rules':
        // 3-bar chart (tallest middle)
        canvas.drawLine(Offset(w * 0.30, h * 0.72), Offset(w * 0.30, h * 0.48), stroke);
        canvas.drawLine(Offset(cx, h * 0.72), Offset(cx, h * 0.24), stroke);
        canvas.drawLine(Offset(w * 0.70, h * 0.72), Offset(w * 0.70, h * 0.40), stroke);
        break;

      case 'know_your_friend':
        // 3 ranked list lines with bullets
        for (final y in [0.32, 0.50, 0.68]) {
          canvas.drawCircle(Offset(w * 0.28, h * y), w * 0.045, fill);
          canvas.drawLine(Offset(w * 0.40, h * y), Offset(w * 0.74, h * y), stroke);
        }
        break;

      case 'who_wrote_that':
        // Diagonal pen nib
        canvas.drawLine(
            Offset(w * 0.26, h * 0.74), Offset(w * 0.72, h * 0.28), stroke);
        canvas.drawLine(
            Offset(w * 0.26, h * 0.74), Offset(w * 0.42, h * 0.70), stroke);
        break;

      case 'how_long_can_you_go':
        // Auction gavel
        canvas.drawLine(
            Offset(w * 0.26, h * 0.74), Offset(w * 0.64, h * 0.36), stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(w * 0.62, h * 0.34),
                width: w * 0.32,
                height: h * 0.16),
            Radius.circular(w * 0.04),
          ),
          stroke,
        );
        break;

      case 'dont_say_same':
        // Prohibition circle + slash
        canvas.drawCircle(Offset(cx, cy), w * 0.26, stroke);
        canvas.drawLine(
            Offset(w * 0.32, h * 0.32), Offset(w * 0.68, h * 0.68), stroke);
        break;

      case 'tabuu':
        // Muted speaker + X
        final spk = Path()
          ..moveTo(w * 0.22, h * 0.42)
          ..lineTo(w * 0.34, h * 0.42)
          ..lineTo(w * 0.48, h * 0.28)
          ..lineTo(w * 0.48, h * 0.72)
          ..lineTo(w * 0.34, h * 0.58)
          ..lineTo(w * 0.22, h * 0.58)
          ..close();
        canvas.drawPath(spk, stroke);
        canvas.drawLine(
            Offset(w * 0.60, h * 0.40), Offset(w * 0.76, h * 0.60), stroke);
        canvas.drawLine(
            Offset(w * 0.76, h * 0.40), Offset(w * 0.60, h * 0.60), stroke);
        break;

      case 'activity':
        // Lightning bolt
        final bolt = Path()
          ..moveTo(w * 0.56, h * 0.20)
          ..lineTo(w * 0.32, h * 0.54)
          ..lineTo(w * 0.50, h * 0.54)
          ..lineTo(w * 0.44, h * 0.80)
          ..lineTo(w * 0.68, h * 0.46)
          ..lineTo(w * 0.50, h * 0.46)
          ..close();
        canvas.drawPath(bolt, stroke);
        break;

      case 'twit':
        // Hash #
        canvas.drawLine(Offset(w * 0.30, h * 0.40), Offset(w * 0.70, h * 0.40), stroke);
        canvas.drawLine(Offset(w * 0.30, h * 0.60), Offset(w * 0.70, h * 0.60), stroke);
        canvas.drawLine(Offset(w * 0.42, h * 0.26), Offset(w * 0.38, h * 0.74), stroke);
        canvas.drawLine(Offset(w * 0.62, h * 0.26), Offset(w * 0.58, h * 0.74), stroke);
        break;

      case 'steady_hands':
        // Target bullseye ring (steady balance)
        canvas.drawCircle(Offset(cx, cy), w * 0.27, stroke);
        canvas.drawCircle(Offset(cx, cy), w * 0.09, fill);
        break;

      case 'unique_answers':
        // Gem / diamond facet
        final gem = Path()
          ..moveTo(w * 0.34, h * 0.28)
          ..lineTo(w * 0.66, h * 0.28)
          ..lineTo(w * 0.78, h * 0.46)
          ..lineTo(cx, h * 0.76)
          ..lineTo(w * 0.22, h * 0.46)
          ..close();
        canvas.drawPath(gem, stroke);
        break;

      case 'onu':
        // Two angled playing cards
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.24, h * 0.24, w * 0.38, h * 0.52),
            Radius.circular(w * 0.08),
          ),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.38, h * 0.20, w * 0.38, h * 0.52),
            Radius.circular(w * 0.08),
          ),
          fill..color = accent.withValues(alpha: 0.24),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.38, h * 0.20, w * 0.38, h * 0.52),
            Radius.circular(w * 0.08),
          ),
          stroke,
        );
        break;

      case 'doodle_rush':
        // Angled brush / pencil stroke + squiggle
        canvas.drawLine(
          Offset(w * 0.30, h * 0.68),
          Offset(w * 0.70, h * 0.26),
          stroke,
        );
        final squiggle = Path()
          ..moveTo(w * 0.22, h * 0.74)
          ..quadraticBezierTo(w * 0.42, h * 0.80, w * 0.58, h * 0.72)
          ..quadraticBezierTo(w * 0.70, h * 0.66, w * 0.78, h * 0.74);
        canvas.drawPath(squiggle, stroke);
        break;

      case 'street_deal':
        // House roof + tower outline
        final roof = Path()
          ..moveTo(w * 0.22, h * 0.48)
          ..lineTo(cx, h * 0.24)
          ..lineTo(w * 0.78, h * 0.48);
        canvas.drawPath(roof, stroke);
        canvas.drawRect(
          Rect.fromLTRB(w * 0.28, h * 0.48, w * 0.72, h * 0.76),
          stroke,
        );
        break;

      default:
        // Discussion Starter: speech bubble with 3 dots
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(cx, cy), width: w * 0.56, height: h * 0.40),
            Radius.circular(w * 0.12),
          ),
          stroke,
        );
        for (final dx in [-0.12, 0.0, 0.12]) {
          canvas.drawCircle(Offset(cx + w * dx, cy), w * 0.035, fill);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _GameGlyphPainter oldDelegate) =>
      oldDelegate.id != id || oldDelegate.accent != accent;
}

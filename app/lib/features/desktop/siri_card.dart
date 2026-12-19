import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/background_bridge.dart' show OverlayMode;
import '../../core/desktop/overlay_window.dart';

/// The palette of each state: listening is a cool aurora (cyan, indigo, violet, pink),
/// thinking is warmer and brighter, a result is fresh mint-to-sky, an error is coral to amber.
List<Color> glowColors(OverlayMode mode) => switch (mode) {
  OverlayMode.listening => const [
    Color(0xFF22D3EE),
    Color(0xFF6366F1),
    Color(0xFFC084FC),
    Color(0xFFF472B6),
  ],
  OverlayMode.thinking => const [
    Color(0xFFFBBF24),
    Color(0xFFF472B6),
    Color(0xFF8B5CF6),
    Color(0xFF38BDF8),
  ],
  OverlayMode.result => const [
    Color(0xFF34D399),
    Color(0xFF2DD4BF),
    Color(0xFF38BDF8),
    Color(0xFF818CF8),
  ],
  OverlayMode.error => const [
    Color(0xFFFB7185),
    Color(0xFFF97316),
    Color(0xFFFBBF24),
    Color(0xFFE879F9),
  ],
};

/// Fonts that exist on the usual desktops, best looking first (the default can fall back to a
/// monospace face on Linux).
const _fonts = [
  'Ubuntu',
  'Inter',
  'Segoe UI',
  'Noto Sans',
  'Cantarell',
  'Roboto',
  'DejaVu Sans',
];

/// The small assistant card: a glass panel with a glowing, breathing orb that follows the
/// voice, the status line and the words. Fills the (transparent) window.
class SiriCard extends StatefulWidget {
  const SiriCard({super.key, required this.card, required this.level});

  final ValueListenable<OverlayCard?> card;

  /// Microphone loudness 0..1.
  final ValueListenable<double> level;

  @override
  State<SiriCard> createState() => _SiriCardState();
}

class _SiriCardState extends State<SiriCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _t = Duration.zero;
  double _smooth = 0;
  final _paint = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      final dt = (d - _t).inMicroseconds / 1e6;
      _t = d;
      // The orb eases towards the voice level instead of jumping.
      _smooth += (widget.level.value - _smooth) * (1 - math.exp(-dt * 10));
      _paint.value++;
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _paint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<OverlayCard?>(
      valueListenable: widget.card,
      builder: (context, card, _) {
        final mode = card?.mode ?? OverlayMode.listening;
        final colors = glowColors(mode);
        return Padding(
          padding: const EdgeInsets.all(12),
          child: TweenAnimationBuilder<double>(
            key: const ValueKey('card-in'),
            tween: Tween(begin: 0.9, end: 1),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, scale, child) => Opacity(
              opacity: ((scale - 0.9) / 0.1).clamp(0, 1),
              child: Transform.scale(scale: scale, child: child),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 132,
                  child: RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _OrbPainter(
                              repaint: _paint,
                              time: () => _t,
                              level: () => _smooth,
                              colors: colors,
                              mode: mode,
                            ),
                          ),
                        ),
                        if (mode == OverlayMode.result ||
                            mode == OverlayMode.error)
                          Icon(
                            mode == OverlayMode.result
                                ? Icons.check_rounded
                                : Icons.priority_high_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: _TextBlock(card: card, accent: colors[0]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A glass sphere: a rotating colour sweep inside, a bright highlight, a soft halo, and rings
/// that spread out with the voice.
class _OrbPainter extends CustomPainter {
  _OrbPainter({
    required Listenable repaint,
    required this.time,
    required this.level,
    required this.colors,
    required this.mode,
  }) : super(repaint: repaint);

  final Duration Function() time;
  final double Function() level;
  final List<Color> colors;
  final OverlayMode mode;

  @override
  void paint(Canvas canvas, Size size) {
    final speed = switch (mode) {
      OverlayMode.thinking => 2.4,
      OverlayMode.listening => 1.0,
      _ => 0.5,
    };
    final t = time().inMicroseconds / 1e6 * speed;
    final live = mode == OverlayMode.listening || mode == OverlayMode.thinking;
    final lv = live ? level().clamp(0.0, 1.0) : 0.0;
    final c = size.center(Offset.zero);
    final base = math.min(size.width, size.height) * 0.31;
    final r = base * (1 + 0.035 * math.sin(t * 2.0) + lv * 0.22);

    // Outer glow: no panel behind it, so it stays soft and fades out completely.
    canvas.drawCircle(
      c,
      r * 2.1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colors[1].withValues(alpha: 0.38 + lv * 0.25),
            colors[2].withValues(alpha: 0.10),
            colors[2].withValues(alpha: 0),
          ],
          stops: const [0.35, 0.7, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 2.1)),
    );

    // The sphere: a dark core with four colour clouds drifting through it and melting
    // together (added light), cut to a circle.
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.saveLayer(rect.inflate(4), Paint());
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawRect(rect, Paint()..color = const Color(0xFF0A0A1C));
    for (var i = 0; i < colors.length; i++) {
      final a = t * (0.9 + i * 0.37) + i * 1.7;
      final b = t * (0.7 + i * 0.29) + i * 2.3;
      final centre =
          c + Offset(math.cos(a), math.sin(b)) * r * (0.42 + lv * 0.18);
      final cr = r * (0.72 + 0.1 * math.sin(t + i));
      canvas.drawCircle(
        centre,
        cr,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              colors[i].withValues(alpha: 0.62),
              colors[i].withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: cr)),
      );
    }
    // Soft shading: a touch lighter at the top, darker at the lower rim.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.5),
          radius: 1.1,
          colors: [
            Colors.white.withValues(alpha: 0.30),
            Colors.white.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0.35),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
    canvas.restore();

    // A thin rim of light.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = SweepGradient(
          transform: GradientRotation(t * 0.8),
          colors: [
            Colors.white.withValues(alpha: 0.65),
            Colors.white.withValues(alpha: 0.05),
            Colors.white.withValues(alpha: 0.4),
            Colors.white.withValues(alpha: 0.05),
            Colors.white.withValues(alpha: 0.65),
          ],
        ).createShader(rect),
    );

    // One ring that breathes out with the voice.
    if (live) {
      final phase = (t * 0.5) % 1.0;
      canvas.drawCircle(
        c,
        r * (1.08 + phase * 0.7 + lv * 0.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = colors[2].withValues(alpha: (1 - phase) * (0.3 + lv * 0.4)),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.colors != colors || old.mode != mode;
}

// No panel at all: the words get their own dark outline-glow so they read on any window.
const _shadows = [
  Shadow(color: Color(0xFF000000), blurRadius: 3),
  Shadow(color: Color(0xE6000000), blurRadius: 8),
  Shadow(color: Color(0xB3000000), blurRadius: 18),
  Shadow(color: Color(0x80000000), blurRadius: 30),
];

/// What is written: while listening or thinking a small label and the words as they come;
/// once there is a result, the words the user said (in quotes) above the answer.
class _TextBlock extends StatelessWidget {
  const _TextBlock({required this.card, required this.accent});

  final OverlayCard? card;
  final Color accent;

  static TextStyle _style(double size, FontWeight w, Color c) => TextStyle(
    fontFamilyFallback: _fonts,
    color: c,
    fontSize: size,
    height: 1.25,
    fontWeight: w,
    decoration: TextDecoration.none,
    shadows: _shadows,
  );

  @override
  Widget build(BuildContext context) {
    final c = card;
    final said = c?.text ?? '';
    final live =
        c?.mode == OverlayMode.listening || c?.mode == OverlayMode.thinking;
    final Widget content;
    if (live) {
      content = Column(
        key: ValueKey('live-${c?.status}-$said'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (c?.status ?? '').toUpperCase(),
            maxLines: 1,
            style: _style(
              12,
              FontWeight.w700,
              accent,
            ).copyWith(letterSpacing: 1.6),
          ),
          const SizedBox(height: 6),
          Text(
            said,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: _style(21, FontWeight.w600, Colors.white),
          ),
        ],
      );
    } else {
      content = Column(
        key: ValueKey('done-${c?.status}-$said'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (said.isNotEmpty) ...[
            Text(
              '\u201C$said\u201D',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _style(
                14,
                FontWeight.w400,
                const Color(0xCCFFFFFF),
              ).copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            c?.status ?? '',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: _style(22, FontWeight.w700, Colors.white),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 14, 18, 14),
      child: Align(
        alignment: Alignment.centerLeft,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.18),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}

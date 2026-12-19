import 'package:flutter/foundation.dart' show ValueListenable;

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/background_bridge.dart' show OverlayMode;
import '../../core/desktop/overlay_window.dart';

/// Colours of the glow for each state: listening is blue-violet-pink (like Siri), thinking is
/// brighter and faster, a result is calm teal, an error is red.
List<Color> glowColors(OverlayMode mode) => switch (mode) {
  OverlayMode.listening => const [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF22D3EE),
  ],
  OverlayMode.thinking => const [
    Color(0xFFA78BFA),
    Color(0xFF60A5FA),
    Color(0xFFF472B6),
    Color(0xFFFBBF24),
  ],
  OverlayMode.result => const [
    Color(0xFF34D399),
    Color(0xFF22D3EE),
    Color(0xFF60A5FA),
    Color(0xFF5EEAD4),
  ],
  OverlayMode.error => const [
    Color(0xFFFB7185),
    Color(0xFFF97316),
    Color(0xFFE11D48),
    Color(0xFFFBBF24),
  ],
};

/// The small assistant card: a glowing, breathing orb that follows the voice, with the status
/// and the words below it. Fills the (transparent) window; the card has rounded corners.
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
      final target = widget.level.value;
      _smooth += (target - _smooth) * (1 - math.exp(-dt * 12));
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
          padding: const EdgeInsets.all(10),
          child: TweenAnimationBuilder<double>(
            key: const ValueKey('card-in'),
            tween: Tween(begin: 0.85, end: 1),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) => Opacity(
              opacity: ((scale - 0.85) / 0.15).clamp(0, 1),
              child: Transform.scale(scale: scale, child: child),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xEE0B0F1E),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0x33FFFFFF)),
                boxShadow: [
                  BoxShadow(
                    color: colors.first.withValues(alpha: 0.35),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Row(
                  children: [
                    SizedBox(
                      width: 140,
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _OrbPainter(
                            repaint: _paint,
                            time: () => _t,
                            level: () => _smooth,
                            colors: colors,
                            fast: mode == OverlayMode.thinking,
                            calm:
                                mode == OverlayMode.result ||
                                mode == OverlayMode.error,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 14, 18, 14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: Text(
                                card?.status ?? '',
                                key: ValueKey(card?.status),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              card?.text ?? '',
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xBBFFFFFF),
                                fontSize: 14,
                                height: 1.25,
                                decoration: TextDecoration.none,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Soft coloured blobs that drift around a centre and mix additively: the Siri "wave" look.
class _OrbPainter extends CustomPainter {
  _OrbPainter({
    required Listenable repaint,
    required this.time,
    required this.level,
    required this.colors,
    required this.fast,
    required this.calm,
  }) : super(repaint: repaint);

  final Duration Function() time;
  final double Function() level;
  final List<Color> colors;
  final bool fast;
  final bool calm;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time().inMicroseconds / 1e6 * (fast ? 2.4 : 1.0);
    final level = calm ? 0.12 : this.level().clamp(0.0, 1.0);
    final c = size.center(Offset.zero);
    final base = math.min(size.width, size.height) * 0.27;
    // Breathing even in silence; louder voice = bigger, more agitated orb.
    final breathe = 1 + 0.06 * math.sin(t * 2.0);
    final radius = base * breathe * (1 + level * 0.55);
    canvas.saveLayer(Offset.zero & size, Paint());
    for (var i = 0; i < colors.length; i++) {
      final a = t * (0.9 + i * 0.37) + i * math.pi / 2;
      final wander = radius * (0.30 + level * 0.35);
      final center = c + Offset(math.cos(a), math.sin(a * 1.3)) * wander;
      final blobR = radius * (0.85 + 0.15 * math.sin(t * 1.7 + i));
      final paint = Paint()
        ..blendMode = BlendMode.plus
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.45)
        ..shader = RadialGradient(
          colors: [
            colors[i].withValues(alpha: 0.85),
            colors[i].withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: blobR));
      canvas.drawCircle(center, blobR, paint);
    }
    // A bright core makes it read as one lit sphere.
    canvas.drawCircle(
      c,
      radius * 0.38,
      Paint()
        ..blendMode = BlendMode.plus
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.3)
        ..color = Colors.white.withValues(alpha: 0.22 + level * 0.3),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.colors != colors || old.fast != fast || old.calm != calm;
}

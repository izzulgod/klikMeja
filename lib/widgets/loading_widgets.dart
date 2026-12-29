import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Shared shimmer sweep using KlikMeja's warm espresso & cream palette.
class KmWarmShimmer extends StatefulWidget {
  const KmWarmShimmer({
    required this.child,
    this.baseColor = const Color(0xFFEDE6DD),
    this.highlightColor = const Color(0xFFFFF8F0),
    this.duration = const Duration(milliseconds: 1350),
    super.key,
  });

  final Widget child;
  final Color baseColor;
  final Color highlightColor;
  final Duration duration;

  @override
  State<KmWarmShimmer> createState() => _KmWarmShimmerState();
}

class _KmWarmShimmerState extends State<KmWarmShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final t = _controller.value * 2 - 0.5;
      return ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(t - 0.7, -0.3),
          end: Alignment(t + 0.7, 0.3),
          colors: [
            widget.baseColor,
            widget.highlightColor,
            widget.baseColor,
          ],
          stops: const [0.15, 0.5, 0.85],
        ).createShader(bounds),
        child: child,
      );
    },
  );
}

/// Calm, hospitality-themed boot screen shown while restoring an active
/// authenticated session so the Login screen never flashes briefly.
class KmStartupSplash extends StatefulWidget {
  const KmStartupSplash({super.key});

  @override
  State<KmStartupSplash> createState() => _KmStartupSplashState();
}

class _KmStartupSplashState extends State<KmStartupSplash>
    with TickerProviderStateMixin {
  late final AnimationController _enter;
  late final AnimationController _flow;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..forward();
    _flow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _enter.dispose();
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);
    final scale = Tween<double>(begin: 0.96, end: 1.0).animate(fade);

    return Scaffold(
      backgroundColor: KmColors.wash,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: fade,
            child: ScaleTransition(
              scale: scale,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: KmColors.line),
                        boxShadow: [
                          BoxShadow(
                            color: KmColors.ink.withValues(alpha: 0.06),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _flow,
                          builder: (context, _) => KmClocheLogo(
                            size: 52,
                            progress: _flow.value,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'KlikMeja',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 32,
                        height: 1.05,
                        color: KmColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AnimatedBuilder(
                      animation: _flow,
                      builder: (context, _) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Menyiapkan restoranmu',
                            style: TextStyle(
                              color: KmColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 7),
                          for (var i = 0; i < 3; i++) ...[
                            if (i > 0) const SizedBox(width: 4),
                            _SyncedDot(progress: _flow.value, index: i),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SyncedDot extends StatelessWidget {
  const _SyncedDot({required this.progress, required this.index});

  final double progress;
  final int index;

  @override
  Widget build(BuildContext context) {
    final t = (progress + index / 3.0) % 1.0;
    final opacity = (0.22 + 0.78 * math.sin(t * math.pi)).clamp(0.22, 1.0);
    return Container(
      width: 4,
      height: 4,
      decoration: BoxDecoration(
        color: KmColors.orange.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Scalable KlikMeja serving-cloche emblem used for KlikMeja AI and boot splash.
/// Pass [progress] (0..1) for animated rising aroma wisps, or omit for a crisp
/// static icon.
class KmClocheLogo extends StatelessWidget {
  const KmClocheLogo({
    this.size = 28,
    this.progress,
    this.darkSurface = false,
    this.monochromeColor,
    super.key,
  });

  final double size;
  final double? progress;
  final bool darkSurface;
  final Color? monochromeColor;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _ClocheLogoPainter(
      progress: progress,
      darkSurface: darkSurface,
      monochromeColor: monochromeColor,
    ),
  );
}

class _ClocheLogoPainter extends CustomPainter {
  const _ClocheLogoPainter({
    this.progress,
    this.darkSurface = false,
    this.monochromeColor,
  });

  final double? progress;
  final bool darkSurface;
  final Color? monochromeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 52.0;
    canvas.save();
    canvas.scale(scale, scale);

    const cx = 26.0;
    final mono = monochromeColor;
    final isCompact = size.width <= 26;
    final lineStroke = isCompact ? 3.2 : 2.6;

    final domeRect = Rect.fromCircle(
      center: const Offset(cx, 37.5),
      radius: 15.5,
    );

    if (mono == null) {
      final domeFill = Paint()
        ..color = darkSurface
            ? const Color(0xFFFFB184).withValues(alpha: 0.16)
            : KmColors.soft.withValues(alpha: 0.7)
        ..style = PaintingStyle.fill;
      canvas.drawArc(domeRect, math.pi, math.pi, true, domeFill);
    }

    final baseColor = mono ?? (darkSurface ? Colors.white : KmColors.ink);
    final accentColor =
        mono ?? (darkSurface ? const Color(0xFFFFB184) : KmColors.orange);

    final stroke = Paint()
      ..color = baseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawArc(domeRect, math.pi, math.pi, false, stroke);
    canvas.drawLine(const Offset(cx - 19, 41.5), const Offset(cx + 19, 41.5), stroke);

    final knobPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(cx, 19.6), isCompact ? 2.6 : 2.3, knobPaint);

    const xs = [-7.5, 0.0, 7.5];
    const baseYs = [17.0, 14.8, 17.0];
    const staticOffsets = [0.22, 0.48, 0.22];

    for (var i = 0; i < 3; i++) {
      final double t;
      final double alpha;
      if (progress != null) {
        t = (progress! + i / 3.0) % 1.0;
        alpha = math.sin(t * math.pi).clamp(0.0, 1.0);
        if (alpha <= 0.02) continue;
      } else {
        t = staticOffsets[i];
        alpha = mono != null ? 0.92 : (i == 1 ? 0.95 : 0.78);
      }

      final x = cx + xs[i];
      final bottomY = baseYs[i] - t * 6.5;
      final topY = bottomY - (isCompact ? 6.2 : 6.8);
      final midY = (bottomY + topY) / 2;

      final wispPath = Path()
        ..moveTo(x, bottomY)
        ..cubicTo(
          x - 1.8,
          bottomY - 2.2,
          x + 1.8,
          midY - 0.8,
          x,
          topY,
        );

      final wispPaint = Paint()
        ..color = accentColor.withValues(alpha: alpha * 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isCompact ? 2.6 : 2.1
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(wispPath, wispPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ClocheLogoPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.darkSurface != darkSurface ||
      oldDelegate.monochromeColor != monochromeColor;
}

/// Animated skeleton for the Report tab featuring rippling mini sales bars.
class KmReportSkeleton extends StatefulWidget {
  const KmReportSkeleton({super.key});

  @override
  State<KmReportSkeleton> createState() => _KmReportSkeletonState();
}

class _KmReportSkeletonState extends State<KmReportSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bars;

  @override
  void initState() {
    super.initState();
    _bars = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _bars.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: KmColors.ink,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Text(
                  'TOTAL PENJUALAN',
                  style: TextStyle(
                    color: Color(0xFFFFB184),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .5,
                  ),
                ),
                Spacer(),
                Text(
                  'Menghitung...',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            KmWarmShimmer(
              baseColor: const Color(0xFF332923),
              highlightColor: const Color(0xFF4D3E34),
              child: Container(
                width: 168,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF332923),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 8),
            KmWarmShimmer(
              baseColor: const Color(0xFF2B231E),
              highlightColor: const Color(0xFF43362E),
              child: Container(
                width: 210,
                height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFF2B231E),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 54,
              child: AnimatedBuilder(
                animation: _bars,
                builder: (context, _) => Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (index) {
                    final phase = (_bars.value * math.pi * 2) - (index * 0.55);
                    final height = 16.0 + ((math.sin(phase) + 1) / 2) * 34.0;
                    return Expanded(
                      child: Container(
                        height: height,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: index == 4
                              ? KmColors.orange.withValues(alpha: 0.78)
                              : const Color(0xFF4B3D34),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 11),
      Row(
        children: [
          Expanded(child: _metricSkeleton()),
          const SizedBox(width: 9),
          Expanded(child: _metricSkeleton()),
        ],
      ),
      const SizedBox(height: 13),
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: KmColors.line),
        ),
        child: KmWarmShimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bone(width: 116, height: 15, radius: 6),
              const SizedBox(height: 14),
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                Row(
                  children: [
                    _bone(width: 18, height: 10, radius: 4),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _bone(
                                width: i == 0
                                    ? 130
                                    : i == 1
                                    ? 106
                                    : 88,
                                height: 10,
                                radius: 5,
                              ),
                              const Spacer(),
                              _bone(width: 44, height: 8, radius: 4),
                            ],
                          ),
                          const SizedBox(height: 7),
                          _bone(
                            width: double.infinity,
                            height: 5,
                            radius: 5,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );

  Widget _metricSkeleton() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: KmColors.line),
    ),
    child: KmWarmShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _bone(width: 22, height: 22, radius: 7),
          const SizedBox(height: 10),
          _bone(width: 48, height: 20, radius: 6),
          const SizedBox(height: 7),
          _bone(width: 82, height: 9, radius: 4),
        ],
      ),
    ),
  );

  Widget _bone({
    required double width,
    required double height,
    required double radius,
  }) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFEDE6DD),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Creative wave + rotating status indicator inside the AI bubble while
/// waiting for the model to generate a reply.
class KmAiThinkingIndicator extends StatefulWidget {
  const KmAiThinkingIndicator({this.onCancel, super.key});

  final VoidCallback? onCancel;

  @override
  State<KmAiThinkingIndicator> createState() => _KmAiThinkingIndicatorState();
}

class _KmAiThinkingIndicatorState extends State<KmAiThinkingIndicator>
    with SingleTickerProviderStateMixin {
  static const _steps = [
    'Membaca data penjualan 30 hari...',
    'Mencari menu & pola terlaris...',
    'Merangkai insight terbaik...',
  ];

  late final AnimationController _wave;
  Timer? _stepTimer;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat();
    _stepTimer = Timer.periodic(const Duration(milliseconds: 1900), (_) {
      if (!mounted) return;
      setState(() => _step = (_step + 1) % _steps.length);
    });
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          AnimatedBuilder(
            animation: _wave,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                final phase = (_wave.value * math.pi * 2) - (index * 0.9);
                final lift = math.sin(phase);
                return Container(
                  width: 6,
                  height: 10 + ((lift + 1) / 2) * 10,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: index == 1
                        ? KmColors.orange
                        : KmColors.orange.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(99),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: Align(
                key: ValueKey(_step),
                alignment: Alignment.centerLeft,
                child: Text(
                  _steps[_step],
                  style: const TextStyle(
                    color: KmColors.ink2,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      KmWarmShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _line(double.infinity),
            const SizedBox(height: 6),
            _line(196),
          ],
        ),
      ),
      if (widget.onCancel != null) ...[
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: widget.onCancel,
            style: TextButton.styleFrom(
              foregroundColor: KmColors.muted,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Batalkan',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ],
  );

  Widget _line(double width) => Container(
    width: width,
    height: 8,
    decoration: BoxDecoration(
      color: const Color(0xFFEDE6DD),
      borderRadius: BorderRadius.circular(6),
    ),
  );
}

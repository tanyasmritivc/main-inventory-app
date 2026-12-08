import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Mounted once at process startup, above the real app and its navigator.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.ready, required this.child});

  final Future<void> ready;
  final Widget child;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _ready = false;
  bool _finished = false;
  bool? _reduced;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock.addListener(_holdIfNeeded);
    _clock.addStatusListener((status) {
      if (_ready && status == AnimationStatus.completed) {
        setState(() => _finished = true);
      }
    });
    widget.ready.then((_) {
      if (!mounted) return;
      _ready = true;
      if (!_finished && !_clock.isAnimating && _clock.value >= _hold) {
        _clock.forward();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMotion();
  }

  @override
  void didChangeAccessibilityFeatures() => _updateMotion();

  void _updateMotion() {
    // UIKit Reduce Motion and the general disable-animations flag are distinct.
    final reduced =
        View.of(
          context,
        ).platformDispatcher.accessibilityFeatures.reduceMotion ||
        MediaQuery.disableAnimationsOf(context);
    if (_reduced == reduced || _finished) return;
    _reduced = reduced;
    _clock.stop();
    _clock.value = 0;
    _clock.duration = Duration(milliseconds: reduced ? 600 : 1800);
    _clock.forward();
  }

  double get _hold => _reduced == true ? 0.5 : 1.45 / 1.8;

  void _holdIfNeeded() {
    if (!_ready && _clock.value > _hold) {
      _clock.stop();
      _clock.value = _hold;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: !_finished,
          child: IgnorePointer(ignoring: !_finished, child: widget.child),
        ),
        if (!_finished)
          AnimatedBuilder(
            animation: _clock,
            child: RepaintBoundary(
              child: SvgPicture.asset(
                'assets/brand/focus-findez-mark${dark ? '-white' : ''}.svg',
                excludeFromSemantics: true,
              ),
            ),
            builder: (context, mark) {
              final w = MediaQuery.sizeOf(context).width;
              final reduced = _reduced == true;
              final t = _clock.value * (reduced ? .6 : 1.8);
              double segment(double a, double b) =>
                  ((t - a) / (b - a)).clamp(0.0, 1.0);
              double ease(double x) =>
                  x < .5 ? 4 * x * x * x : 1 - math.pow(-2 * x + 2, 3) / 2;
              final f = segment(.1, 1.1);
              final unfocused = reduced || f >= 1
                  ? 0.0
                  : math.pow(2, -10 * f).toDouble();
              final label = ease(reduced ? segment(0, .3) : segment(1.1, 1.42));
              final exit = ease(reduced ? segment(.3, .6) : segment(1.45, 1.8));
              final color = dark
                  ? const Color(0xFFF4F4F5)
                  : const Color(0xFF0B0B0C);
              final size = .3 * w;
              return Opacity(
                opacity: 1 - exit,
                child: Transform.scale(
                  scale: reduced ? 1 : 1 + .035 * exit,
                  child: ColoredBox(
                    color: dark ? const Color(0xFF050506) : Colors.white,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: reduced ? label : ease(segment(0, 1)),
                          child: RepaintBoundary(
                            child: CustomPaint(painter: _Glows(dark)),
                          ),
                        ),
                        Center(
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              reduced
                                  ? 0
                                  : -.045 * w * ease(segment(1.05, 1.4)),
                            ),
                            child: Transform.scale(
                              scale: 1 + .45 * unfocused,
                              child: Opacity(
                                opacity: reduced
                                    ? label
                                    : (segment(.1, .55) * 1.1).clamp(0, 1),
                                child: _blur(
                                  size * .09 * unfocused,
                                  SizedBox.square(dimension: size, child: mark),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: MediaQuery.sizeOf(context).height / 2 + .14 * w,
                          left: 0,
                          right: 0,
                          child: Opacity(
                            opacity: label,
                            child: _blur(
                              reduced ? 0 : .016 * w * (1 - label),
                              Text(
                                'FindEZ',
                                textAlign: TextAlign.center,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  inherit: false,
                                  fontFamily: '.SF Pro Display',
                                  fontSize: .086 * w,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -.03 * .086 * w,
                                  height: 1,
                                  color: color,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _blur(double sigma, Widget child) => ImageFiltered(
    enabled: sigma > 0,
    imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    child: child,
  );
}

class _Glows extends CustomPainter {
  const _Glows(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 1.5;
    final h = size.height * 1.5;
    void glow(double x, double y, double rx, double ry, Color color) {
      canvas.save();
      canvas.translate(
        (size.width - w) / 2 + w * x,
        (size.height - h) / 2 + h * y,
      );
      canvas.scale(w * rx, h * ry);
      final paint = Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          1,
          [color, color.withAlpha(0)],
          [0, .7],
        );
      canvas.drawCircle(Offset.zero, 1, paint);
      canvas.restore();
    }

    glow(
      .18,
      .14,
      .46,
      .34,
      dark ? const Color(0x8CC47848) : const Color(0x99ECB08C),
    );
    glow(
      .86,
      .90,
      .50,
      .38,
      dark ? const Color(0x9E46689E) : const Color(0x9996B6E2),
    );
  }

  @override
  bool shouldRepaint(_Glows oldDelegate) => oldDelegate.dark != dark;
}

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'glass_reveal.dart';

/// One overlay per process. The destination loads and lays out underneath it.
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    required this.ready,
    required this.child,
    this.resources,
  });
  final Future<void> ready;
  final Widget child;
  final Future<GlassResources?>? resources;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  GlassResources? _glass;
  double _time = 0, _lightTime = 0;
  Duration _last = Duration.zero;
  bool _ready = false, _finished = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    widget.ready.then((_) {
      _ready = true;
    });
    (widget.resources ?? GlassResources.load()).then((value) {
      if (!mounted || _finished) {
        value?.dispose();
      } else {
        setState(() => _glass = value);
      }
    });
  }

  bool get _reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;

  void _tick(Duration elapsed) {
    final delta =
        (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    _lightTime += delta;
    final next = _time + delta;
    final time = _ready ? next : math.min(holdTime, next);
    if (time == _time && _reduced) return;
    setState(() {
      _time = time;
      if (_time >= (_reduced ? holdTime + .3 : settleEnd)) {
        _finished = true;
        _ticker.stop();
        _glass?.dispose();
        _glass = null;
      }
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _glass?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = _reduced;
    final frame = GlassFrame(_time);
    final size = MediaQuery.sizeOf(context);
    final tile = math.min(256.0, size.shortestSide / 1.75);
    final markSize =
        tile * (reduced ? GlassFrame(holdTime).logoHalf : frame.logoHalf);
    final wordmark = reduced ? 1.0 : frame.wordmark;
    final revealing = _finished || (!reduced && _time >= openingEnd);
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.scale(
            scale: _finished || reduced ? 1 : frame.screenScale,
            child: ExcludeSemantics(
              excluding: !revealing,
              child: IgnorePointer(ignoring: !revealing, child: widget.child),
            ),
          ),
          if (!_finished && (reduced || _time < openingEnd))
            AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light,
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: reduced
                      ? 1 - ((_time - holdTime) / .3).clamp(0.0, 1.0)
                      : 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (reduced)
                        ColoredBox(
                          color: launchCharcoal,
                          child: Center(
                            child: SvgPicture.asset(
                              'assets/splash/findez-mark-white.svg',
                              width: markSize,
                              height: markSize,
                              excludeFromSemantics: true,
                            ),
                          ),
                        )
                      else
                        CustomPaint(
                          painter: GlassPainter(
                            frame,
                            _lightTime,
                            tile,
                            MediaQuery.devicePixelRatioOf(context),
                            _glass,
                          ),
                        ),
                      if (wordmark > 0)
                        Positioned(
                          top:
                              size.height / 2 +
                              markSize / 2 +
                              18 +
                              (1 - wordmark) * 6,
                          left: 0,
                          right: 0,
                          child: Opacity(
                            opacity: wordmark,
                            child: const Text(
                              'FindEZ AI',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                inherit: false,
                                fontFamily: 'CupertinoSystemText',
                                fontSize: 19,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

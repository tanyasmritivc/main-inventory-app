import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const launchCharcoal = Color(0xff1c1c1e);
const holdTime = 2.6;
const openingTime = 2.95;
const openingEnd = 3.85;
const settleEnd = 4.20;

double _unit(double begin, double end, double t) =>
    ((t - begin) / (end - begin)).clamp(0.0, 1.0);

double smooth(double begin, double end, double t) {
  final x = _unit(begin, end, t);
  return x * x * (3 - 2 * x);
}

double _smoother(double begin, double end, double t) {
  final x = _unit(begin, end, t);
  return x * x * x * (x * (6 * x - 15) + 10);
}

double _spring(double t, double response) {
  if (t <= 0) return 0;
  final wt = 2 * math.pi * t / response;
  return 1 - math.exp(-wt) * (1 + wt);
}

double _reach(double level) {
  var low = 0.0, high = 3.0;
  for (var i = 0; i < 40; i++) {
    final mid = (low + high) / 2;
    if (_spring(mid, .42) < level) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return high - .01;
}

final _landing = _reach(.85);
final _morphStart = _reach(.92);

class GlassFrame {
  GlassFrame(this.t);
  final double t;
  late final grow = _spring(t + .01, .42);
  late final morph = _spring(t - _morphStart, .4);
  late final drop = 1 - smooth(.05, 1, morph);
  late final zoom = .25 * _spring(t, .7) + .75 * _smoother(0, 1.5, t);
  late final release = _spring(t - 1.65, .65);
  late final scale =
      (.2 + .8 * grow) * (1 + .05 * _spring(t - .3, 2.2)) * (1 + .14 * release);
  late final opening = _unit(openingTime, openingEnd, t);
  late final squeeze =
      1 -
      .07 * smooth(2.65, openingTime, t) * (1 - smooth(openingTime, 3.07, t));
  late final logoHalf =
      .55 *
      (1 + .6 * (1 - zoom)) *
      (1 - .045 * _spring(t - .5, 2.4)) *
      (1 - .22 * _spring(t - 1.6, .95)) *
      squeeze *
      (1 + 30 * math.pow(opening, 4));
  late final bold = .015 * (1 - zoom) + .16 * smooth(.05, .6, opening);
  late final hole = smooth(0, .14, opening);
  late final fade = smooth(.5, 1, opening);
  late final wordmark = smooth(2.1, 2.5, t) * (1 - smooth(2.6, 2.9, t));
  late final screenScale =
      1 + .1 * math.pow(1 - smooth(openingTime, settleEnd, t), 3);

  // Scalar slots follow glass_reveal.frag, with vectors flattened in place.
  void configure(
    ui.FragmentShader shader,
    Size size,
    double tile,
    double dpr,
    double lightTime,
  ) {
    final band = .2 + .2 * drop;
    final rippleAge = math.max(0.0, t - _landing);
    final values = <double>[
      // Viewport, then geometry.
      size.width / 2, size.height / 2, tile, dpr,
      scale, 2 + 3 * morph, 1 - smooth(.55, 1, release),
      smooth(0, .08, t) * (1 - smooth(.45, 1, release)),
      // Mark and glass surface.
      logoHalf,
      bold,
      .05 * (1 - smooth(.3, .95, grow)),
      1 - smooth(.5, .95, grow),
      .15 * (1 - smooth(.4, .95, grow)),
      drop,
      1 + .8 * drop,
      .8 * (.5 + .5 * drop),
      // Surround and bevel.
      smooth(0, .03, t) * (1 - smooth(.04, .08, t)),
      1 + .9 * rippleAge,
      .6 * smooth(_landing, _landing + .06, t) * math.exp(-rippleAge / .6),
      smooth(1.35, 1.6, t),
      band * scale, smooth(.35, 1, morph), release, band * (1 - release),
      // Moving light and the opening.
      -1.6 + 3.2 * _smoother(.9, 1.5, t), .9 * _smoother(.4, 2, t),
      lightTime, hole, fade,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
  }
}

class GlassResources {
  GlassResources._(this.shader, this.image);
  final ui.FragmentShader shader;
  final ui.Image image;

  static Future<GlassResources?> load() async {
    ui.Image? image;
    ui.FragmentShader? shader;
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/glass_reveal.frag',
      );
      final bytes = await rootBundle.load('assets/splash/findez-mark-sdf.png');
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      try {
        image = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
      shader = program.fragmentShader();
      shader.setImageSampler(0, image, filterQuality: FilterQuality.none);
      return GlassResources._(shader, image);
    } catch (_) {
      shader?.dispose();
      image?.dispose();
      return null;
    }
  }

  void dispose() {
    shader.dispose();
    image.dispose();
  }
}

class GlassPainter extends CustomPainter {
  GlassPainter(this.frame, this.lightTime, this.tile, this.dpr, this.resources);
  final GlassFrame frame;
  final double lightTime, tile, dpr;
  final GlassResources? resources;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    if (frame.t == 0) {
      canvas.drawColor(launchCharcoal, BlendMode.srcOver);
      return;
    }
    final shader = resources?.shader;
    if (shader == null) {
      _paintFallback(canvas, size);
      return;
    }
    frame.configure(shader, size, tile, dpr, lightTime);
    var rect = bounds;
    if (frame.t < openingTime) {
      canvas.drawColor(launchCharcoal, BlendMode.srcOver);
      rect = Rect.fromCenter(
        center: bounds.center,
        width: tile * 1.8,
        height: tile * 1.8,
      ).intersect(bounds);
    }
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  void _paintFallback(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final diameter =
        tile *
        .55 *
        (1 - .045 * _spring(frame.t - .5, 2.4)) *
        (1 - .22 * _spring(frame.t - 1.6, .95)) *
        (.2 + .8 * frame.grow) *
        frame.squeeze *
        (1 + 30 * math.pow(frame.opening, 4));
    final opacity = 1 - frame.fade;
    if (frame.hole > 0) canvas.saveLayer(bounds, Paint());
    canvas.drawColor(
      launchCharcoal.withValues(alpha: opacity),
      BlendMode.srcOver,
    );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(diameter / 76);
    canvas.translate(-50, -50);
    final appear = smooth(0, .08, frame.t);
    if (frame.t < 1.65) {
      canvas.drawPath(
        _mark,
        Paint()
          ..color = const Color(
            0xffa5b2cc,
          ).withValues(alpha: .32 * appear * (1 - smooth(.9, 1.65, frame.t)))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawPath(
      _mark,
      Paint()..color = Colors.white.withValues(alpha: appear * opacity),
    );
    if (frame.hole > 0) {
      final cut = Paint()
        ..blendMode = BlendMode.dstOut
        ..color = Colors.white.withValues(alpha: frame.hole);
      canvas.drawPath(_mark, cut);
      canvas.drawPath(
        _mark,
        cut
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = frame.bold * 76,
      );
    }
    canvas.restore();
    if (frame.hole > 0) canvas.restore();
  }

  @override
  bool shouldRepaint(GlassPainter old) => true;
}

// Exact outline of the supplied four-tile mark, in its SVG coordinates.
final _mark = Path()
  ..moveTo(12, 24)
  ..arcToPoint(
    const Offset(24, 12),
    radius: const Radius.circular(12),
    clockwise: true,
  )
  ..lineTo(40.5, 12)
  ..arcToPoint(
    const Offset(45.5, 17),
    radius: const Radius.circular(5),
    clockwise: true,
  )
  ..lineTo(45.5, 38.5)
  ..arcToPoint(
    const Offset(50, 43),
    radius: const Radius.circular(4.5),
    clockwise: false,
  )
  ..arcToPoint(
    const Offset(54.5, 38.5),
    radius: const Radius.circular(4.5),
    clockwise: false,
  )
  ..lineTo(54.5, 17)
  ..arcToPoint(
    const Offset(59.5, 12),
    radius: const Radius.circular(5),
    clockwise: true,
  )
  ..lineTo(76, 12)
  ..arcToPoint(
    const Offset(88, 24),
    radius: const Radius.circular(12),
    clockwise: true,
  )
  ..lineTo(88, 40.5)
  ..arcToPoint(
    const Offset(83, 45.5),
    radius: const Radius.circular(5),
    clockwise: true,
  )
  ..lineTo(61.5, 45.5)
  ..arcToPoint(
    const Offset(57, 50),
    radius: const Radius.circular(4.5),
    clockwise: false,
  )
  ..arcToPoint(
    const Offset(61.5, 54.5),
    radius: const Radius.circular(4.5),
    clockwise: false,
  )
  ..lineTo(83, 54.5)
  ..arcToPoint(
    const Offset(88, 59.5),
    radius: const Radius.circular(5),
    clockwise: true,
  )
  ..lineTo(88, 76)
  ..arcToPoint(
    const Offset(76, 88),
    radius: const Radius.circular(12),
    clockwise: true,
  )
  ..lineTo(59.5, 88)
  ..arcToPoint(
    const Offset(54.5, 83),
    radius: const Radius.circular(5),
    clockwise: true,
  )
  ..lineTo(54.5, 61.5)
  ..arcToPoint(
    const Offset(50, 57),
    radius: const Radius.circular(4.5),
    clockwise: false,
  )
  ..arcToPoint(
    const Offset(45.5, 61.5),
    radius: const Radius.circular(4.5),
    clockwise: false,
  )
  ..lineTo(45.5, 83)
  ..arcToPoint(
    const Offset(40.5, 88),
    radius: const Radius.circular(5),
    clockwise: true,
  )
  ..lineTo(24, 88)
  ..arcToPoint(
    const Offset(12, 76),
    radius: const Radius.circular(12),
    clockwise: true,
  )
  ..lineTo(12, 59.5)
  ..arcToPoint(
    const Offset(17, 54.5),
    radius: const Radius.circular(5),
    clockwise: true,
  )
  ..lineTo(38.5, 54.5)
  ..arcToPoint(
    const Offset(43, 50),
    radius: const Radius.circular(4.5),
    clockwise: false,
  )
  ..arcToPoint(
    const Offset(38.5, 45.5),
    radius: const Radius.circular(4.5),
    clockwise: false,
  )
  ..lineTo(17, 45.5)
  ..arcToPoint(
    const Offset(12, 40.5),
    radius: const Radius.circular(5),
    clockwise: true,
  )
  ..close();

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const authBackground = Color(0xff0b0b0c);
const _folder = 'assets/auth_photos/';

class AuthPhotoCarousel extends StatefulWidget {
  const AuthPhotoCarousel({super.key});

  @override
  State<AuthPhotoCarousel> createState() => _AuthPhotoCarouselState();
}

class _AuthPhotoCarouselState extends State<AuthPhotoCarousel>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3950),
  );
  late final _photos = rootBundle
      .loadString('${_folder}labels.json')
      .then(
        (source) => (jsonDecode(source) as List).cast<Map<String, dynamic>>(),
      );
  Timer? _start;
  int _index = 0;
  bool _running = false;
  bool _reduce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock.addStatusListener((status) {
      if (status == AnimationStatus.completed && _running) {
        setState(() => _index = (_index + 1) % 4);
        _clock.reset();
        _schedule();
      }
    });
  }

  void _schedule() {
    _start?.cancel();
    _start = Timer(const Duration(milliseconds: 150), () {
      if (mounted && _running) _clock.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _sync();

  void _sync() {
    _reduce = MediaQuery.disableAnimationsOf(context);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final run =
        !_reduce &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed);
    if (run != _running) {
      _running = run;
      if (run) {
        _schedule();
      } else {
        _start?.cancel();
        _clock.stop();
      }
    }
    if (_reduce) {
      _index = 0;
      _clock.reset();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _start?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FutureBuilder(
      future: _photos,
      builder: (context, snapshot) {
        final photos = snapshot.data;
        if (photos == null) return const SizedBox.expand();
        return AnimatedBuilder(
          animation: _clock,
          builder: (context, _) {
            final time = _clock.value * 3.95;
            final fade = ((time - 3.25) / .7).clamp(0.0, 1.0);
            return Stack(
              fit: StackFit.expand,
              children: [
                _Frame(photo: photos[_index], time: time, still: _reduce),
                if (!_reduce)
                  Opacity(
                    opacity: fade,
                    child: _Frame(
                      photo: photos[(_index + 1) % photos.length],
                      time: 0,
                      still: false,
                    ),
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x77000000),
                        Colors.transparent,
                        Colors.transparent,
                        authBackground,
                      ],
                      stops: [0, .22, .64, 1],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      photos.length,
                      (i) => Container(
                        width: i == _index ? 18 : 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i == _index ? Colors.white : Colors.white38,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

class _Frame extends StatelessWidget {
  const _Frame({required this.photo, required this.time, required this.still});
  final Map<String, dynamic> photo;
  final double time;
  final bool still;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final size = (photo['size'] as List).cast<int>();
      final progress = (time / 3.25).clamp(0.0, 1.0);
      final factor =
          math.max(bounds.maxWidth / size[0], bounds.maxHeight / size[1]) *
          (still ? 1.0 : 1.04 + .06 * progress);
      final width = factor * size[0];
      final height = factor * size[1];
      final left = (bounds.maxWidth - width) / 2;
      final labels = (photo['labels'] as List).cast<Map<String, dynamic>>();
      final firstLabelY = labels
          .map((label) => (label['y'] as num).toDouble())
          .reduce(math.min);
      final centeredTop =
          (bounds.maxHeight - height) / 2 - (still ? 0.0 : 6 * progress);
      // Move the entire photo so labels remain attached as the crop changes.
      final safeTop =
          MediaQuery.viewPaddingOf(context).top + 8 - firstLabelY * factor;
      final top = math
          .max(centeredTop, safeTop)
          .clamp(math.min(0.0, bounds.maxHeight - height), 0.0)
          .toDouble();
      final scan = (time / .9).clamp(0.0, 1.0) * bounds.maxHeight;
      return Stack(
        children: [
          Positioned(
            left: left,
            top: top,
            width: width,
            height: height,
            child: Image.asset(
              "$_folder${photo['photo']}",
              fit: BoxFit.fill,
              excludeFromSemantics: true,
            ),
          ),
          for (final label in labels)
            if (still ||
                scan >=
                    (top + label['y'] * factor).clamp(0.0, bounds.maxHeight))
              Positioned(
                left: left + label['x'] * factor,
                top: top + label['y'] * factor,
                width: label['w'] * factor,
                height: label['h'] * factor,
                child: Transform.scale(
                  scale: still
                      ? 1
                      : .92 +
                            .08 *
                                ((time -
                                            .9 *
                                                ((top + label['y'] * factor) /
                                                        bounds.maxHeight)
                                                    .clamp(0.0, 1.0)) /
                                        .2)
                                    .clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 2),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 7,
                          blurStyle: BlurStyle.outer,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 3,
                                horizontal: 8,
                              ),
                              child: Text.rich(
                                TextSpan(
                                  text: label['name'],
                                  children: [
                                    if (label['count'] != null)
                                      TextSpan(
                                        text: " × ${label['count']}",
                                        style: const TextStyle(
                                          color: Color(0xff434fa8),
                                        ),
                                      ),
                                  ],
                                ),
                                textScaler: TextScaler.noScaling,
                                style: const TextStyle(
                                  fontFamily: 'CupertinoSystemText',
                                  color: authBackground,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          if (!still && time > 0 && time < .9)
            Positioned(
              left: 0,
              right: 0,
              top: scan,
              height: 1,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white,
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

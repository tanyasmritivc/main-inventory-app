import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

enum HomePetalArt {
  low,
  bell,
  people,
  chat,
  tag,
  sheet,
  camera,
  mark;

  String path(Brightness brightness) {
    if (this == mark) {
      return 'assets/home_v4/logo/home_findez_glass_${brightness.name}';
    }
    final suffix = brightness == Brightness.light ? '_light' : '';
    return 'assets/home_v4/suggestions/home_sugg_$name$suffix';
  }
}

class _Frames {
  final images = <ui.Image>[];
  final ends = <Duration>[];
  Duration? readyAt;

  ui.Image? at(Duration time) {
    for (var i = 0; i < ends.length; i++) {
      if (time < ends[i]) return images[i];
    }
    return null;
  }
}

class _Playback extends ChangeNotifier {
  final frames = <String, _Frames>{};
  Duration elapsed = Duration.zero;
  bool finished = false;

  void prepare(String path) {
    if (finished || frames.containsKey(path)) return;
    final sequence = _Frames();
    frames[path] = sequence;
    unawaited(_decode(path, sequence));
  }

  Future<void> _decode(String path, _Frames sequence) async {
    ui.Codec? codec;
    try {
      final bytes = await rootBundle.load('${path}_dropin.webp');
      if (finished) return;
      codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      var end = Duration.zero;
      for (var i = 0; i < codec.frameCount && !finished; i++) {
        final frame = await codec.getNextFrame();
        if (finished) {
          frame.image.dispose();
          break;
        }
        end += frame.duration;
        sequence.images.add(frame.image);
        sequence.ends.add(end);
        sequence.readyAt ??= elapsed;
      }
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'Home icons',
          silent: true,
        ),
      );
    } finally {
      codec?.dispose();
    }
  }

  void tick(Duration value) {
    elapsed = value;
    notifyListeners();
  }

  void finish() {
    if (finished) return;
    finished = true;
    notifyListeners();
    for (final sequence in frames.values) {
      for (final image in sequence.images) {
        image.dispose();
      }
    }
    frames.clear();
  }
}

class HomePetalIntro extends StatefulWidget {
  const HomePetalIntro({super.key, required this.child});
  final Widget child;
  @override
  State<HomePetalIntro> createState() => _HomePetalIntroState();
}

class _HomePetalIntroState extends State<HomePetalIntro>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static bool playedThisLaunch = false;
  final playback = _Playback();
  final surface = GlobalKey();
  late final Ticker ticker;
  bool watching = false;
  Brightness? previousBrightness;

  @override
  void initState() {
    super.initState();
    ticker = createTicker(_tick);
    playback.finished = playedThisLaunch;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (previousBrightness != null &&
        previousBrightness != brightness &&
        !playback.finished) {
      ticker.stop();
      playback.finish();
      playedThisLaunch = true;
    }
    previousBrightness = brightness;
    if (playback.finished || watching) return;
    watching = true;
    WidgetsBinding.instance.addPostFrameCallback(_firstAppearance);
  }

  void _firstAppearance(Duration _) {
    if (!mounted || playback.finished) return;
    // Home can already be mounted behind the launch animation or a pushed
    // route. Start when its scroll surface first receives hit tests.
    final box = surface.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.attached && box.hasSize && !box.size.isEmpty) {
      final hit = HitTestResult();
      WidgetsBinding.instance.hitTestInView(
        hit,
        box.localToGlobal(box.size.center(Offset.zero)),
        View.of(context).viewId,
      );
      if (hit.path.any((entry) => identical(entry.target, box))) {
        if (playedThisLaunch || MediaQuery.disableAnimationsOf(context)) {
          playback.finish();
        } else {
          ticker.start();
        }
        playedThisLaunch = true;
        return;
      }
    }
    // Observe the next real frame, without driving frames on a hidden page.
    WidgetsBinding.instance.addPostFrameCallback(_firstAppearance);
  }

  void _tick(Duration elapsed) {
    if (MediaQuery.disableAnimationsOf(context) ||
        elapsed >= const Duration(milliseconds: 3000)) {
      ticker.stop();
      playback.finish();
    } else {
      playback.tick(elapsed);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && ticker.isActive) {
      ticker.stop();
      playback.finish();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    playback.finish();
    playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _IntroScope(
    playback: playback,
    child: Listener(
      key: surface,
      behavior: HitTestBehavior.translucent,
      child: widget.child,
    ),
  );
}

class _IntroScope extends InheritedWidget {
  const _IntroScope({required this.playback, required super.child});
  final _Playback playback;
  @override
  bool updateShouldNotify(_IntroScope oldWidget) =>
      playback != oldWidget.playback;
}

class SuggestedPetalOrder extends InheritedWidget {
  const SuggestedPetalOrder({
    super.key,
    required this.index,
    required super.child,
  });
  final int index;
  @override
  bool updateShouldNotify(SuggestedPetalOrder oldWidget) =>
      index != oldWidget.index;
}

class HomePetal extends StatelessWidget {
  const HomePetal(this.art, {super.key, required this.slot, this.chatDelay});
  final HomePetalArt art;
  final double slot;
  final Duration? chatDelay;

  @override
  Widget build(BuildContext context) {
    final size = chatDelay == null ? 96.0 : 86.0;
    final index =
        context
            .dependOnInheritedWidgetOfExactType<SuggestedPetalOrder>()
            ?.index ??
        0;
    final delay = chatDelay ?? Duration(milliseconds: 100 + 250 * index);
    final playback = context
        .dependOnInheritedWidgetOfExactType<_IntroScope>()
        ?.playback;
    final path = art.path(Theme.of(context).brightness);
    Widget image = Image.asset(
      '$path.png',
      width: size,
      height: size,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );
    if (playback != null) {
      final animate = !MediaQuery.disableAnimationsOf(context);
      if (animate && !playback.finished) playback.prepare(path);
      image = AnimatedBuilder(
        animation: playback,
        child: image,
        builder: (context, still) {
          final sequence = playback.frames[path];
          final readyAt = sequence?.readyAt;
          final time = playback.elapsed - delay;
          final frame = animate && readyAt != null && readyAt <= delay
              ? sequence!.at(time.isNegative ? Duration.zero : time)
              : null;
          // Retain the still's image stream across frames and theme swaps.
          return Stack(
            children: [
              Opacity(opacity: frame == null ? 1 : 0, child: still),
              if (frame != null)
                RawImage(image: frame, width: size, height: size),
            ],
          );
        },
      );
    }
    return IgnorePointer(
      child: SizedBox.square(
        dimension: slot,
        child: OverflowBox(
          minWidth: size,
          maxWidth: size,
          minHeight: size,
          maxHeight: size,
          child: image,
        ),
      ),
    );
  }
}

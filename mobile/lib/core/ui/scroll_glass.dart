import 'app_colors.dart';
import 'scroll_edges.dart';
import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Bounded blur that dissolves toward the scrollable content.
class ScrollGlass extends StatelessWidget {
  const ScrollGlass({
    super.key,
    required this.child,
    this.top = true,
    this.tint = true,
    this.edges,
  });
  final Widget child;
  final bool top;
  final bool tint;
  final ScrollEdges? edges;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final darkCanvas = theme.brightness == Brightness.dark
        ? theme.scaffoldBackgroundColor.toARGB32()
        : null;
    final background = darkCanvas != null ? AppColors.background : Colors.white;
    final material = IgnorePointer(
      child: !kIsWeb && Platform.isIOS
          ? ExcludeSemantics(
              child: UiKitView(
                key: ValueKey((top, tint, darkCanvas)),
                viewType: 'com.findez.app/scroll-material',
                hitTestBehavior: PlatformViewHitTestBehavior.transparent,
                creationParamsCodec: const StandardMessageCodec(),
                creationParams: {
                  'top': top,
                  'tint': tint,
                  if (darkCanvas != null) 'darkCanvas': darkCanvas,
                },
              ),
            )
          : BackdropGroup(
              child: LayoutBuilder(
                builder: (context, bounds) => Stack(
                  children: [
                    // Eight non-overlapping strips keep the blur bounded. A quadratic
                    // falloff softens the last edge without 24 distinct blur passes.
                    // Each strip samples the same backdrop,
                    // avoiding feedback seams from previously painted strips.
                    for (var i = 0; i < 8; i++)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: bounds.maxHeight * (top ? i : 7 - i) / 8,
                        height: bounds.maxHeight / 8,
                        child: ClipRect(
                          child: BackdropFilter.grouped(
                            filter: ImageFilter.blur(
                              sigmaX: 15 * (1 - i / 8) * (1 - i / 8),
                              sigmaY: 15 * (1 - i / 8) * (1 - i / 8),
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    if (tint)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: top
                                  ? Alignment.topCenter
                                  : Alignment.bottomCenter,
                              end: top
                                  ? Alignment.bottomCenter
                                  : Alignment.topCenter,
                              colors: [
                                background.withValues(alpha: .85),
                                background.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
    final tracker = edges;
    return Stack(
      children: [
        Positioned.fill(
          child: tracker == null
              ? material
              : ValueListenableBuilder(
                  valueListenable: tracker,
                  child: material,
                  builder: (_, state, blur) => (top ? state.top : state.bottom)
                      ? blur!
                      : const SizedBox.shrink(),
                ),
        ),
        child,
      ],
    );
  }
}

/// Measures only when controls actually change size, not on every stream chunk.
class ReportSize extends SingleChildRenderObjectWidget {
  const ReportSize({super.key, required this.onSize, required super.child});
  final ValueChanged<Size> onSize;
  @override
  RenderObject createRenderObject(BuildContext context) => _ReportSize(onSize);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderProxyBox renderObject,
  ) {
    (renderObject as _ReportSize).onSize = onSize;
  }
}

class _ReportSize extends RenderProxyBox {
  _ReportSize(this.onSize);
  ValueChanged<Size> onSize;
  Size? _previous;
  @override
  void performLayout() {
    super.performLayout();
    if (_previous == size) return;
    _previous = size;
    final measured = size;
    WidgetsBinding.instance.addPostFrameCallback((_) => onSize(measured));
  }
}

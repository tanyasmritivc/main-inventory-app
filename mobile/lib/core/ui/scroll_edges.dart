import 'package:flutter/widgets.dart';

/// Tracks the vertical list beneath floating controls, including first layout,
/// changes in content height and viewport resizes.
class ScrollEdges extends ValueNotifier<({bool top, bool bottom})> {
  ScrollEdges() : super((top: false, bottom: false));
  bool _alive = true;
  ({bool top, bool bottom})? _next;

  void measure(ScrollMetrics metrics) {
    if (metrics.axis != Axis.vertical) return;
    final next = (
      top: metrics.extentBefore > .5,
      bottom: metrics.extentAfter > .5,
    );
    if (_next == next || (_next == null && value == next)) return;
    final scheduled = _next != null;
    _next = next;
    if (!scheduled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_alive) return;
        value = _next!;
        _next = null;
      });
    }
  }

  Widget track(Widget child) => NotificationListener<ScrollMetricsNotification>(
    onNotification: (n) {
      if (n.depth == 0) measure(n.metrics);
      return false;
    },
    child: NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0) measure(n.metrics);
        return false;
      },
      child: child,
    ),
  );

  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }
}

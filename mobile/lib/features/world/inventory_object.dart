import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'user_context.dart';

class InventoryObject extends StatefulWidget {
  const InventoryObject(
    this.name,
    this.size, {
    super.key,
    this.kit,
    this.thinking = false,
  });
  final String name;
  final double size;
  final String? kit;
  final bool thinking;
  @override
  State<InventoryObject> createState() => _InventoryObjectState();
}

class _InventoryObjectState extends State<InventoryObject>
    with WidgetsBindingObserver {
  ScrollPosition? _position;
  bool _visible = true, _scheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (_position != position) {
      _position?.removeListener(_scheduleVisibility);
      _position = position;
      _position?.addListener(_scheduleVisibility);
    }
    _scheduleVisibility();
  }

  void _scheduleVisibility() {
    if (_scheduled || _position == null) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport == null) return;
      final visible = MatrixUtils.transformRect(
        box.getTransformTo(viewport),
        box.paintBounds,
      ).overlaps(viewport.paintBounds);
      if (visible != _visible) setState(() => _visible = visible);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => setState(() {});

  @override
  void dispose() {
    _position?.removeListener(_scheduleVisibility);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode = Theme.of(context).brightness.name;
    final kit = widget.kit ?? UserContext.of(context).kit;
    final asset = widget.name == 'bin' && kit != 'mixed'
        ? 'bin_$kit'
        : widget.name;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final animate =
        _visible &&
        (widget.name != 'avatar' || widget.thinking) &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    final suffix = animate ? '.webp' : '_still.png';
    return ExcludeSemantics(
      child: Image.asset(
        'assets/inventory/${asset}_$mode$suffix',
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
      ),
    );
  }
}

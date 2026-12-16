import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'native_presentation.dart';

class AppMenuItem {
  const AppMenuItem(
    this.id,
    this.title,
    this.symbol, {
    this.destructive = false,
    this.enabled = true,
  });
  final String id, title, symbol;
  final bool destructive, enabled;
  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'symbol': symbol,
    'destructive': destructive,
    'enabled': enabled,
  };
}

/// Real UIMenu on iOS; the existing Flutter menu interaction elsewhere.
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    this.label = 'Options',
    this.useNative = true,
    this.glass = true,
    this.child,
  });
  final List<AppMenuItem> items;
  final ValueChanged<String> onSelected;
  final String label;
  final bool useNative, glass;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    if (useNative && usesNativePresentation) {
      final button = NativeToolbarButton(
        symbol: child == null ? 'ellipsis' : null,
        glass: child == null && glass,
        label: label,
        items: items,
        onSelected: onSelected,
      );
      return child == null
          ? button
          : Stack(
              children: [
                ExcludeSemantics(child: child!),
                Positioned.fill(child: button),
              ],
            );
    }
    return PopupMenuButton<String>(
      tooltip: label,
      icon: child == null ? const Icon(Icons.more_horiz) : null,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final item in items)
          PopupMenuItem(
            value: item.id,
            enabled: item.enabled,
            child: Text(
              item.title,
              style: item.destructive
                  ? TextStyle(color: Theme.of(context).colorScheme.error)
                  : null,
            ),
          ),
      ],
      child: child,
    );
  }
}

class NativeToolbarButton extends StatefulWidget {
  const NativeToolbarButton({
    super.key,
    this.symbol = 'ellipsis',
    this.monogram,
    this.loading = false,
    required this.label,
    this.onPressed,
    this.items = const [],
    this.onSelected,
    this.glass = true,
    this.symbolSize,
  });
  final String? symbol;
  final String label;
  final String? monogram;
  final bool loading;
  final VoidCallback? onPressed;
  final List<AppMenuItem> items;
  final ValueChanged<String>? onSelected;
  final bool glass;
  final double? symbolSize;
  @override
  State<NativeToolbarButton> createState() => _NativeToolbarButtonState();
}

class _NativeToolbarButtonState extends State<NativeToolbarButton> {
  MethodChannel? channel;
  Map<String, dynamic> get config => {
    'symbol': widget.symbol,
    if (widget.monogram != null) 'monogram': widget.monogram,
    'loading': widget.loading,
    'label': widget.label,
    'glass': widget.glass,
    if (widget.symbolSize != null) 'symbolSize': widget.symbolSize,
    'enabled':
        widget.onPressed != null ||
        (widget.items.isNotEmpty && widget.onSelected != null),
    'dark': Theme.of(context).brightness == Brightness.dark,
    'items': [for (final item in widget.items) item.toMap()],
  };
  void configure() {
    channel?.invokeMethod<void>('configure', config);
  }

  @override
  void didUpdateWidget(NativeToolbarButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    configure();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    configure();
  }

  @override
  void dispose() {
    channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: UiKitView(
      viewType: 'com.findez.app/toolbar-control',
      creationParamsCodec: const StandardMessageCodec(),
      creationParams: config,
      onPlatformViewCreated: (id) {
        channel = MethodChannel('com.findez.app/toolbar-control/$id');
        channel!.setMethodCallHandler((call) async {
          if (!mounted || call.method != 'selected') return;
          if (call.arguments == '__press__') {
            widget.onPressed?.call();
          } else if (widget.items.any((item) => item.id == call.arguments)) {
            widget.onSelected?.call(call.arguments as String);
          }
        });
        configure();
      },
    ),
  );
}

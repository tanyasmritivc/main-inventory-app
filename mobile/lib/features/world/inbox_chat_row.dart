import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/native_presentation.dart';
import 'inventory_object.dart';

Widget inboxAvatar(bool primary, double size, {bool thinking = false}) {
  final art = InventoryObject('avatar', size, thinking: thinking);
  return primary
      ? art
      : ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: art,
        );
}

class InboxChatRow extends StatelessWidget {
  const InboxChatRow({
    super.key,
    this.id,
    this.primary = false,
    required this.title,
    this.preview,
    required this.time,
    required this.onTap,
    this.onDelete,
  });
  final bool primary;
  final String? id, preview;
  final String title, time;
  final VoidCallback onTap;
  final Future<void> Function()? onDelete;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    const lines = 2;
    final tile = ListTile(
      key: ValueKey(primary ? 'open-inbox-chat' : 'inbox-thread-$id'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      minTileHeight: preview == null ? 46 : 54,
      minVerticalPadding: 4,
      tileColor: primary
          ? Theme.of(context).colorScheme.surfaceContainerHighest
          : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Text(title, maxLines: lines, overflow: TextOverflow.ellipsis),
      subtitle: preview == null
          ? null
          : Text(preview!, maxLines: lines, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (time.isNotEmpty) Text(time),
          const Icon(Icons.chevron_right, size: 16),
        ],
      ),
      onTap: onTap,
    );
    if (usesNativePresentation) {
      final theme = Theme.of(context);
      final args = <String, Object>{
        'title': title,
        'preview': preview ?? '',
        'time': time,
        'primary': primary,
        'lines': lines,
        'deletable': onDelete != null,
        'dark': theme.brightness == Brightness.dark,
        'titleSize': scale.scale(theme.textTheme.bodyMedium?.fontSize ?? 16),
        'detailSize': scale.scale(theme.textTheme.bodySmall?.fontSize ?? 13),
      };
      return Stack(
        children: [
          ExcludeSemantics(
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: tile,
            ),
          ),
          Positioned.fill(
            child: _NativeRow(args: args, onTap: onTap, onDelete: onDelete),
          ),
        ],
      );
    }
    if (onDelete == null) return tile;
    return Dismissible(
      key: ValueKey('swipe-$id'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.error,
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.all(16),
        child: const Icon(
          Icons.delete_outline,
          color: Colors.white,
          semanticLabel: 'Delete chat',
        ),
      ),
      confirmDismiss: (_) async {
        await onDelete!();
        return false;
      },
      child: tile,
    );
  }
}

class _NativeRow extends StatefulWidget {
  const _NativeRow({required this.args, required this.onTap, this.onDelete});
  final Map<String, Object> args;
  final VoidCallback onTap;
  final Future<void> Function()? onDelete;
  @override
  State<_NativeRow> createState() => _NativeRowState();
}

class _NativeRowState extends State<_NativeRow> {
  MethodChannel? channel;
  @override
  void didUpdateWidget(_NativeRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!mapEquals(oldWidget.args, widget.args)) {
      channel?.invokeMethod<void>('update', widget.args);
    }
  }

  @override
  void dispose() {
    channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: 'com.findez.app/inbox-row',
    creationParams: widget.args,
    creationParamsCodec: const StandardMessageCodec(),
    gestureRecognizers: {
      Factory<HorizontalDragGestureRecognizer>(
        HorizontalDragGestureRecognizer.new,
      ),
    },
    onPlatformViewCreated: (id) {
      if (!mounted) return;
      channel = MethodChannel('com.findez.app/inbox-row/$id')
        ..setMethodCallHandler((call) async {
          if (!mounted) return;
          if (call.method == 'open') widget.onTap();
          if (call.method == 'delete') await widget.onDelete?.call();
        });
      channel!.invokeMethod<void>('update', widget.args);
    },
  );
}

import 'package:mobile/core/ui/app_typography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/native_presentation.dart';
import 'inventory_object.dart';
import '../../core/ui/app_colors.dart';
import 'home_petal.dart';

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
    this.petalDelay = const Duration(milliseconds: 700),
    required this.title,
    this.preview,
    this.draftCount,
    required this.time,
    required this.onTap,
    this.onDelete,
  });
  final int? draftCount;
  final Duration petalDelay;
  final bool primary;
  final String? id, preview;
  final String title, time;
  final VoidCallback onTap;
  final Future<void> Function()? onDelete;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    final lines = scale.scale(16) > 20 ? 2 : 1;
    final avatar = HomePetal(
      HomePetalArt.mark,
      slot: 54,
      chatDelay: petalDelay,
    );
    final theme = Theme.of(context);
    final subtitle = draftCount == null
        ? preview
        : '●  $draftCount ${draftCount == 1 ? "item" : "items"} not saved';
    final titleStyle = primary
        ? theme.textTheme.titleMedium?.copyWith(
            fontWeight: AppTypography.medium,
          )
        : null;
    final tile = ListTile(
      key: ValueKey(primary ? 'open-inbox-chat' : 'inbox-thread-$id'),
      contentPadding: primary
          ? const EdgeInsetsDirectional.symmetric(horizontal: 14)
          : const EdgeInsetsDirectional.only(end: 6),
      minTileHeight: primary ? 76 : 54,
      minVerticalPadding: 4,
      minLeadingWidth: 54,
      horizontalTitleGap: primary ? 18 : null,
      leading: !primary
          ? null
          : usesNativePresentation
          ? const SizedBox.square(dimension: 54)
          : avatar,
      title: Text(
        title,
        style: titleStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: !primary && draftCount == null
                  ? null
                  : TextStyle(color: AppColors.link(theme.brightness)),
            ),
      trailing: primary
          ? Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            )
          : time.isEmpty
          ? null
          : Text(time),
      onTap: onTap,
    );
    if (usesNativePresentation) {
      final theme = Theme.of(context);
      final args = <String, Object>{
        'title': title,
        'preview': subtitle ?? '',
        'draft': draftCount != null,
        'time': time,
        'primary': primary,
        'lines': lines,
        'deletable': onDelete != null,
        'dark': theme.brightness == Brightness.dark,
        'titleSize': scale.scale(
          titleStyle?.fontSize ?? theme.textTheme.bodyMedium?.fontSize ?? 16,
        ),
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
          if (primary)
            PositionedDirectional(
              start: 14,
              top: 0,
              bottom: 0,
              child: Center(child: avatar),
            ),
          Positioned.fill(
            child: _NativeRow(args: args, onTap: onTap, onDelete: onDelete),
          ),
        ],
      );
    }
    final chatTile = Theme(
      data: theme.copyWith(
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
      ),
      child: tile,
    );
    if (onDelete == null) return chatTile;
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
      child: chatTile,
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

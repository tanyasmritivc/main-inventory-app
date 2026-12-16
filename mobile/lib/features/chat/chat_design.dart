import 'package:flutter/material.dart';

/// Colours scoped to conversations. System accessibility settings and the
/// existing app text theme supply the typography.
class ChatPalette {
  const ChatPalette(this.dark);
  factory ChatPalette.of(BuildContext context) =>
      ChatPalette(Theme.of(context).brightness == Brightness.dark);
  final bool dark;
  Color get canvas => dark ? const Color(0xff0e0e10) : const Color(0xfff2f2f6);
  Color get card => dark ? const Color(0xff1c1c1e) : Colors.white;
  Color get inner => dark ? const Color(0xff262629) : const Color(0xfff1f1f5);
  Color get ink => dark ? const Color(0xfff5f5f7) : const Color(0xff111114);
  Color get inverse => dark ? const Color(0xff111114) : Colors.white;
  Color get secondary =>
      dark ? const Color(0xff8e8e93) : const Color(0xff86868c);
  Color get faint => dark ? const Color(0xff5d5d63) : const Color(0xffb4b4ba);
  Color get divider => dark ? const Color(0xff2c2c30) : const Color(0xffe6e6eb);
  Color get link => dark ? const Color(0xff9aa6f5) : const Color(0xff3f4cc2);
  Color get success => dark ? const Color(0xff7fd1a0) : const Color(0xff2f9e63);
  Color get dim => Colors.black.withValues(alpha: dark ? .55 : .28);
  ThemeData theme(ThemeData base) => base.copyWith(
    scaffoldBackgroundColor: canvas,
    dividerColor: divider,
    colorScheme: base.colorScheme.copyWith(
      surface: card,
      surfaceContainer: card,
      surfaceContainerHighest: inner,
      onSurface: ink,
      onSurfaceVariant: secondary,
    ),
    cardTheme: base.cardTheme.copyWith(
      color: card,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: card,
      modalBackgroundColor: card,
      modalBarrierColor: dim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(34)),
      showDragHandle: true,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ink,
        foregroundColor: inverse,
        disabledBackgroundColor: ink.withValues(alpha: .35),
        minimumSize: const Size(0, 48),
        shape: const StadiumBorder(),
      ),
    ),
    checkboxTheme: base.checkboxTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    snackBarTheme: base.snackBarTheme.copyWith(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(color: inverse),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

class ChatPetal extends StatelessWidget {
  const ChatPetal(this.size, {super.key});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset(
    ChatPalette.of(context).dark
        ? 'assets/home_glass/home_icon_mark.png'
        : 'assets/home_glass/light/home_icon_mark_light.png',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}

class ChatCard extends StatelessWidget {
  const ChatCard({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry margin, padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: margin,
    child: Material(
      color: ChatPalette.of(context).card,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class ChatTile extends StatelessWidget {
  const ChatTile(this.icon, {super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: ChatPalette.of(context).inner,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(10),
        topRight: Radius.circular(7),
        bottomLeft: Radius.circular(7),
        bottomRight: Radius.circular(7),
      ),
    ),
    child: Icon(icon, size: 18, color: ChatPalette.of(context).ink),
  );
}

class ChatReplyChip extends StatelessWidget {
  const ChatReplyChip(
    this.label, {
    super.key,
    required this.onPressed,
    this.detail,
  });
  final String label;
  final String? detail;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final c = ChatPalette.of(context);
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 38),
        foregroundColor: c.ink,
        side: BorderSide(color: c.divider),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (detail != null && detail!.isNotEmpty)
            Text(
              detail!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: c.secondary),
            ),
        ],
      ),
    );
  }
}

class ChatStatusTag extends StatelessWidget {
  const ChatStatusTag(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: ChatPalette.of(context).inner,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    ),
  );
}

class ChatSuccess extends StatelessWidget {
  const ChatSuccess({super.key});
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 15,
    backgroundColor: Colors.white,
    child: Icon(
      Icons.check_circle,
      size: 30,
      color: ChatPalette.of(context).success,
    ),
  );
}

Future<T?> showChatSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
  bool showDragHandle = true,
}) {
  final palette = ChatPalette.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    barrierColor: palette.dim,
    sheetAnimationStyle: AnimationStyle(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
    ),
    builder: (context) => Padding(
      padding: const EdgeInsets.all(8),
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(34),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDragHandle)
                ExcludeSemantics(
                  child: Container(
                    width: 36,
                    height: 5,
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: palette.faint,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              Flexible(child: builder(context)),
            ],
          ),
        ),
      ),
    ),
  );
}

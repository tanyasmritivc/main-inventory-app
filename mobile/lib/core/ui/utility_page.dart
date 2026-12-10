import '../app_theme.dart';
import 'package:flutter/material.dart';
import 'app_text.dart';
import 'scroll_edges.dart';
import 'scroll_glass.dart';
import 'glass_control.dart';

/// Shared presentation for secondary pages, without changing the main shell.
class UtilityPage extends StatefulWidget {
  const UtilityPage({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.showBackButton = true,
    this.extendBodyToBottom = false,
    this.onBack,
    this.floatingActionButton,
  });
  final String title;
  final bool showBackButton, extendBodyToBottom;
  final VoidCallback? onBack;
  final Widget body;
  final Widget? floatingActionButton;
  final List<Widget> actions;

  @override
  State<UtilityPage> createState() => _UtilityPageState();
}

class _UtilityPageState extends State<UtilityPage> {
  final _edges = ScrollEdges();
  final _compact = ValueNotifier(false);

  @override
  void dispose() {
    _edges.dispose();
    _compact.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: AppTheme.isDark(context)
            ? theme.colorScheme.outlineVariant
            : AppTheme.controlBorder(context),
        width: AppTheme.isDark(context) ? .5 : 1,
      ),
    );
    return AppTypography(
      child: Theme(
        data: theme.copyWith(
          inputDecorationTheme: theme.inputDecorationTheme.copyWith(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: border,
            enabledBorder: border,
            disabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: BorderSide(color: theme.colorScheme.primary),
            ),
          ),
        ),
        child: Scaffold(
          backgroundColor: AppTheme.isDark(context)
              ? const Color(0xFF0E0E10)
              : const Color(0xFFF2F2F4),
          floatingActionButton: widget.floatingActionButton,
          body: Stack(
            children: [
              Positioned.fill(
                child: SafeArea(
                  top: false,
                  bottom: !widget.extendBodyToBottom,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
                        _compact.value =
                            n.metrics.extentBefore >=
                            MediaQuery.textScalerOf(context).scale(40) + 12;
                      }
                      return false;
                    },
                    child: _edges.track(widget.body),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ScrollGlass(
                  edges: _edges,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          if (widget.showBackButton &&
                              (widget.onBack != null ||
                                  Navigator.canPop(context)))
                            GlassControl(
                              radius: 30,
                              child: BackButton(onPressed: widget.onBack),
                            ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ValueListenableBuilder(
                              valueListenable: _compact,
                              builder: (_, show, _) => AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                child: show
                                    ? IgnorePointer(
                                        child: ExcludeSemantics(
                                          child: AppText(
                                            widget.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleMedium,
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          ),
                          for (final action in widget.actions)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 6,
                              ),
                              child: GlassControl(radius: 30, child: action),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: ScrollGlass(
                    top: false,
                    edges: _edges,
                    child: SizedBox(
                      height: MediaQuery.paddingOf(context).bottom + 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Place first in the page's scrollable so the title travels with its content.
class UtilityHeading extends StatelessWidget {
  const UtilityHeading(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: MediaQuery.viewPaddingOf(context).top + 58,
      bottom: 12,
    ),
    child: Semantics(
      header: true,
      child: AppText(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: MediaQuery.textScalerOf(context).scale(16) >= 28
            ? Theme.of(context).textTheme.titleLarge
            : Theme.of(context).textTheme.headlineLarge,
      ),
    ),
  );
}

class UtilitySection extends StatelessWidget {
  const UtilitySection(this.title, {super.key, this.description});
  final String title;
  final String? description;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(title, style: Theme.of(context).textTheme.titleSmall),
        if (description != null) ...[
          const SizedBox(height: 5),
          UtilityHint(description!),
        ],
      ],
    ),
  );
}

class UtilityHint extends StatelessWidget {
  const UtilityHint(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => AppText(
    text,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      height: 1.5,
    ),
  );
}

class UtilityCard extends StatelessWidget {
  const UtilityCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: Theme.of(context).colorScheme.outlineVariant,
        width: AppTheme.isDark(context) ? .5 : 1,
      ),
    ),
    child: child,
  );
}

class UtilityEmpty extends StatelessWidget {
  const UtilityEmpty({
    super.key,
    this.icon,
    this.artwork,
    required this.title,
    required this.message,
  });
  final IconData? icon;
  final Widget? artwork;
  final String title, message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
    child: Column(
      children: [
        artwork ??
            Icon(
              icon,
              size: 26,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
        const SizedBox(height: 14),
        AppText(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        AppText(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

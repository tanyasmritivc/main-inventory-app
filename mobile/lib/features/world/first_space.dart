import 'package:mobile/core/ui/app_typography.dart';
import 'inventory_object.dart';
import 'user_context.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/appearance_controller.dart';
import '../../core/ui/native_presentation.dart';
import '../inventory/space_directory.dart';

const _lightInk = Color(0xff0a0a0b);
const _lightMuted = Color(0xff6e6e73);

enum FirstSpaceAction { extract, spreadsheet, chat }

FirstSpaceAction? completedCaptureAction(Map<String, dynamic> capture) {
  final receipt = capture['receipt'];
  if (capture['status'] != 'saved' ||
      receipt is! Map ||
      receipt['saved_count'] is! int ||
      receipt['saved_count'] <= 0) {
    return null;
  }
  return switch (capture['source_kind']) {
    'text' => FirstSpaceAction.chat,
    'spreadsheet' => FirstSpaceAction.spreadsheet,
    'photo' || 'photo_scan' || null => FirstSpaceAction.extract,
    _ => null,
  };
}

class _Arrival extends StatelessWidget {
  const _Arrival(this.child);
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 250),
    builder: (_, value, content) => Opacity(opacity: value, child: content),
    child: child,
  );
}

class FirstSpaceAskLanding extends StatelessWidget {
  const FirstSpaceAskLanding({
    super.key,
    required this.composer,
    required this.onStart,
    required this.height,
    this.composerLift,
  });
  final Widget composer;
  final VoidCallback onStart;
  final double height;
  final double? composerLift;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final base = dark ? const Color(0xff151515) : const Color(0xfff2f2f5);
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ComposerAnchor(
                viewportHeight: height,
                lift: composerLift,
                child: composer,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _Arrival(
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, .6, 1],
                        colors: [
                          base,
                          dark ? base.withValues(alpha: .6) : base,
                          base.withValues(alpha: 0),
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: height < 530 ? 8 : 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Create your first space',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: dark ? null : _lightInk,
                              fontSize: 20,
                              fontWeight: AppTypography.medium,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Snap a shelf. FindEZ does the rest.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 15,
                              color: dark
                                  ? const Color(0xff8e8e93)
                                  : _lightMuted,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _StartButton(onStart: onStart),
                        ],
                      ),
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

// Lift the composer into the available space above the onboarding card.
// Its existing bottom padding supplies the gap between the two.
class _ComposerAnchor extends SingleChildRenderObjectWidget {
  const _ComposerAnchor({
    required this.viewportHeight,
    required this.lift,
    required super.child,
  });
  final double viewportHeight;
  final double? lift;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _CenteredComposer(viewportHeight, lift);
  @override
  void updateRenderObject(
    BuildContext context,
    _CenteredComposer renderObject,
  ) {
    if (renderObject.viewportHeight != viewportHeight ||
        renderObject.lift != lift) {
      renderObject.viewportHeight = viewportHeight;
      renderObject.lift = lift;
      renderObject.markNeedsLayout();
    }
  }
}

class _CenteredComposer extends RenderShiftedBox {
  _CenteredComposer(this.viewportHeight, this.lift) : super(null);
  double viewportHeight;
  double? lift;
  @override
  void performLayout() {
    final box = child!;
    box.layout(constraints, parentUsesSize: true);
    final freeHeight = math.max(0.0, viewportHeight - box.size.height);
    final top = math.max(
      0.0,
      freeHeight / 2 - (lift ?? math.min(36.0, freeHeight * .12)),
    );
    (box.parentData! as BoxParentData).offset = Offset(0, top);
    size = constraints.constrain(
      Size(box.size.width, top + box.size.height - 20),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.onStart, this.wide = false});
  final VoidCallback onStart;
  final bool wide;
  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return Material(
      color: light
          ? _lightInk
          : wide
          ? const Color(0xff1f1f1f)
          : Colors.white,
      borderRadius: BorderRadius.circular(wide ? 25 : 21),
      child: InkWell(
        onTap: onStart,
        borderRadius: BorderRadius.circular(wide ? 25 : 21),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: wide ? 50 : 44),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 8 : 28,
              vertical: 8,
            ),
            child: Center(
              widthFactor: wide ? null : 1,
              heightFactor: 1,
              child: Text(
                'Start now',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: light || wide ? Colors.white : Colors.black,
                  fontSize: wide ? 17 : 16,
                  fontWeight: AppTypography.regular,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FirstSpaceDirectory extends StatelessWidget {
  const FirstSpaceDirectory({super.key, required this.onStart});
  final VoidCallback onStart;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    const rowExtent =
        SpaceDirectoryTile.placeholderHeight + SpaceDirectoryTile.rowGap;
    return _Arrival(
      LayoutBuilder(
        builder: (context, box) => Stack(
          alignment: Alignment.topCenter,
          children: [
            IgnorePointer(
              child: ExcludeSemantics(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback:
                      (dark
                              ? const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  stops: [0, .4, .56, .7, .85, 1],
                                  colors: [
                                    Colors.white,
                                    Color(0xe6ffffff),
                                    Color(0x2effffff),
                                    Color(0x0fffffff),
                                    Colors.transparent,
                                    Colors.transparent,
                                  ],
                                )
                              : const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  stops: [0, .30, .40, .48],
                                  colors: [
                                    Colors.white,
                                    Color(0xe6ffffff),
                                    Color(0x14ffffff),
                                    Colors.transparent,
                                  ],
                                ))
                          .createShader,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 4; i++)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: SpaceDirectoryTile.rowGap,
                          ),
                          child: SpaceDirectoryTile.placeholder(context, i),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (!dark)
              const Positioned(
                top: 2 * rowExtent - 4 - 60,
                left: 0,
                right: 0,
                height: 60,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00ffffff), Colors.white],
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 2 * rowExtent - 4),
              child: Column(
                children: [
                  Text(
                    'Nothing here yet',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 15,
                      color: dark
                          ? const Color(0xff636366)
                          : const Color(0xff8e8e93),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create your first space',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: dark ? null : _lightInk,
                      fontSize: 26,
                      fontWeight: AppTypography.medium,
                      letterSpacing: -.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Snap a shelf. FindEZ lists every part.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 16,
                      color: dark ? const Color(0xffa1a1a1) : _lightMuted,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: math.min(310, box.maxWidth - 40),
                    child: _StartButton(onStart: onStart, wide: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<FirstSpaceAction?> showFirstSpaceSheet(
  BuildContext context, {
  UserContext? profile,
}) async {
  final user = profile ?? UserContext.of(context);
  final destination = user.spaceName?.trim();
  final addHint = destination == null || destination.isEmpty
      ? 'Describe what you want to add'
      : 'Add 20 zip ties to $destination';
  final choices = [
    (
      FirstSpaceAction.extract,
      'Snap a shelf',
      'camera',
      'Find and count items in a photo',
    ),
    (FirstSpaceAction.chat, 'Just tell FindEZ', 'bubble', addHint),
    (FirstSpaceAction.spreadsheet, user.importTitle, 'sheets', user.importHint),
  ];
  if (usesNativePresentation) {
    final result = await NativePresentation.show(
      context,
      model: {
        'kind': 'addStuff',
        'title': 'Add stuff',
        'textSizeFactor':
            (AppearanceScope.maybeOf(context)?.textSize ?? AppTextSize.standard)
                .factor,
        'sections': [
          {
            'rows': [
              for (final (action, title, artwork, detail) in choices)
                {
                  'id': action.name,
                  'title': title,
                  'subtitle': detail,
                  'inventoryArtwork': artwork,
                  'disclosure': true,
                },
            ],
          },
        ],
      },
    );
    if (!context.mounted) return null;
    if (result?['error'] case final String error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
    return FirstSpaceAction.values
        .where((action) => action.name == result?['action'])
        .firstOrNull;
  }
  final reduce = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<FirstSpaceAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: reduce
        ? Duration.zero
        : const Duration(milliseconds: 160),
    transitionBuilder: (_, _, _, child) => child,
    pageBuilder: (ctx, animation, _) {
      final theme = Theme.of(ctx);
      final dark = theme.brightness == Brightness.dark;
      final ink = dark ? Colors.white : _lightInk;
      final panelColor = dark
          ? const Color(0xff1e1e1e)
          : Colors.white.withValues(alpha: .92);
      void close([FirstSpaceAction? action]) {
        if (ModalRoute.of(ctx)?.isCurrent == true) Navigator.pop(ctx, action);
      }

      Widget tile(
        FirstSpaceAction action,
        String label,
        String asset,
        String hint,
      ) {
        return Material(
          color: Colors.transparent,
          child: ListTile(
            leading: InventoryObject(asset, 44),
            subtitle: Text(hint, maxLines: 2, overflow: TextOverflow.ellipsis),
            title: Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                color: ink,
                fontWeight: AppTypography.medium,
              ),
            ),
            trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
            onTap: () => close(action),
          ),
        );
      }

      Widget frostedPanel(Widget panel) => dark
          ? panel
          : ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                child: panel,
              ),
            );

      Widget present(Widget panel) {
        if (reduce) return panel;
        return AnimatedBuilder(
          animation: animation,
          builder: (_, child) => Transform.translate(
            offset: Offset(
              0,
              24 * (1 - Curves.easeOutCubic.transform(animation.value)),
            ),
            child: child,
          ),
          child: panel,
        );
      }

      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              onTap: () => close(),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: ColoredBox(
                  color: dark
                      ? const Color(0x66000000)
                      : Colors.black.withValues(alpha: .25),
                ),
              ),
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.all(8),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: present(
                Dismissible(
                  key: const ValueKey('first-space-sheet'),
                  direction: DismissDirection.down,
                  onDismissed: (_) => close(),
                  child: frostedPanel(
                    Material(
                      clipBehavior: Clip.antiAlias,
                      color: panelColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(36),
                        side: BorderSide(
                          color: dark
                              ? Colors.white.withValues(alpha: .07)
                              : Colors.black.withValues(alpha: .06),
                        ),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 36,
                              height: 5,
                              decoration: BoxDecoration(
                                color: dark
                                    ? Colors.white.withValues(alpha: .22)
                                    : Colors.black.withValues(alpha: .18),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Add stuff',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: ink,
                                      fontSize: 20,
                                      fontWeight: AppTypography.medium,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Close',
                                  onPressed: () => close(),
                                  icon: CircleAvatar(
                                    radius: 16,
                                    backgroundColor: dark
                                        ? Colors.white.withValues(alpha: .10)
                                        : Colors.black.withValues(alpha: .06),
                                    child: Icon(
                                      CupertinoIcons.xmark,
                                      size: 12,
                                      color: dark
                                          ? const Color(0xffc7c7cc)
                                          : const Color(0xff3c3c43),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            for (final (action, title, artwork, detail)
                                in choices)
                              tile(action, title, artwork, detail),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

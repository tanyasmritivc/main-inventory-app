import 'package:mobile/core/ui/app_typography.dart';
import '../chat/chat_design.dart';
import 'package:mobile/core/ui/app_colors.dart';
import '../../core/ui/native_menu_button.dart';
import '../../core/ui/native_presentation.dart';
import '../../core/app_theme.dart';
import 'smooth_typing_hint.dart';
import '../chat/voice_composer_session.dart';
import '../chat/voice_composer_panel.dart';
import '../onboarding/sample_scan.dart' show TrialCameraPulse;
import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// A compact chat composer. All capture and voice behavior belongs to Chat.
class WorldComposer extends StatefulWidget {
  const WorldComposer({
    super.key,
    this.attachmentKey,
    this.conversation = false,
    this.hintOverride,
    this.onFirstCamera,
    this.onCamera,
    this.sourceChips,
    this.menuOpen = false,
    this.onSourceSelected,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onAttach,
    required this.onVoice,
    this.onVoiceStart,
    this.onVoiceEnd,
    this.onVoiceCancel,
    this.voiceTranscript = '',
    this.voiceSession,
    required this.onSend,
    this.onStop,
    required this.busy,
    required this.listening,
    required this.compact,
  });
  final bool conversation;
  final GlobalKey? attachmentKey;
  final String? hintOverride;
  final VoidCallback? onFirstCamera, onCamera;
  final Widget? sourceChips;
  final bool menuOpen;
  final ValueChanged<String>? onSourceSelected;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback? onAttach, onVoice, onSend, onStop;
  final VoidCallback? onVoiceStart, onVoiceEnd, onVoiceCancel;
  final String voiceTranscript;
  final VoiceComposerSession? voiceSession;
  final bool busy, listening, compact;
  @override
  State<WorldComposer> createState() => _WorldComposerState();
}

class _WorldComposerState extends State<WorldComposer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Timer? _timer;
  int? _voicePointer;
  bool _holdingVoice = false;

  late final AnimationController _typing;
  bool _showHint = false;
  int _idea = 0;
  bool _erasing = false, _active = true, _enabled = false;
  static const _ideas = [
    'Where did I put my drill?',
    'Organize my pantry',
    'Add items from a photo',
    'What needs restocking?',
  ];

  @override
  void initState() {
    super.initState();
    _typing = AnimationController(vsync: this)
      ..addStatusListener(_typingStatus);
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_reset);
    widget.focusNode.addListener(_reset);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    _reset();
  }

  @override
  void didUpdateWidget(WorldComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_reset);
      widget.controller.addListener(_reset);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_reset);
      widget.focusNode.addListener(_reset);
    }
    if (oldWidget.hintOverride != widget.hintOverride ||
        oldWidget.busy != widget.busy ||
        oldWidget.listening != widget.listening ||
        oldWidget.controller != widget.controller ||
        oldWidget.focusNode != widget.focusNode) {
      _reset();
    }
  }

  bool get _canAnimate =>
      widget.hintOverride == null &&
      _enabled &&
      _active &&
      !widget.busy &&
      !widget.listening &&
      !widget.focusNode.hasFocus &&
      widget.controller.text.isEmpty;

  void _reset() {
    _timer?.cancel();
    _erasing = false;
    _typing.stop();
    _typing.value = 0;
    _showHint = false;
    if (mounted) setState(() {});
    if (_canAnimate) _timer = Timer(const Duration(seconds: 3), _type);
  }

  void _type() {
    if (!mounted || !_canAnimate) return;
    setState(() => _showHint = true);
    _typing.duration = Duration(milliseconds: _ideas[_idea].length * 32);
    _typing.reverseDuration = Duration(milliseconds: _ideas[_idea].length * 18);
    _typing.forward(from: 0);
  }

  void _typingStatus(AnimationStatus status) {
    if (!mounted || !_canAnimate) return;
    if (status == AnimationStatus.completed) {
      _timer = Timer(const Duration(seconds: 3), () {
        if (!mounted || !_canAnimate) return;
        _erasing = true;
        _typing.reverse();
      });
    } else if (status == AnimationStatus.dismissed && _erasing) {
      _erasing = false;
      setState(() => _idea = (_idea + 1) % _ideas.length);
      _timer = Timer(const Duration(milliseconds: 180), _type);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) widget.onVoiceCancel?.call();
    _active = state == AppLifecycleState.resumed;
    _reset();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _typing.dispose();
    widget.controller.removeListener(_reset);
    widget.focusNode.removeListener(_reset);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final voice = widget.voiceSession;
    if (voice == null) return _idleComposer(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    // The recording panel replaces the mic while the finger is still down.
    // Observe release above both panels so a long hold can finish transcription.
    return Listener(
      onPointerUp: (event) {
        if (_holdingVoice && event.pointer == _voicePointer) {
          _holdingVoice = false;
          widget.onVoiceEnd?.call();
        }
      },
      onPointerCancel: (event) {
        if (_holdingVoice && event.pointer == _voicePointer) {
          _holdingVoice = false;
          widget.onVoiceCancel?.call();
        }
      },
      child: AnimatedBuilder(
        animation: voice,
        builder: (context, _) {
          final content = AnimatedSwitcher(
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 350),
            switchInCurve: voiceCurve,
            switchOutCurve: voiceCurve,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [
                ...previous.map(
                  (child) => Positioned.fill(
                    child: OverflowBox(
                      minHeight: 0,
                      maxHeight: double.infinity,
                      alignment: Alignment.topCenter,
                      child: IgnorePointer(child: child),
                    ),
                  ),
                ),
                if (current != null) current,
              ],
            ),
            child: voice.active
                ? _ComposerSurface(
                    key: const ValueKey('voice-composer-active'),
                    active: true,
                    child: VoiceComposerPanel(session: voice),
                  )
                : ConstrainedBox(
                    key: const ValueKey('voice-composer-idle'),
                    constraints: BoxConstraints(minHeight: 48),
                    child: _idleComposer(context),
                  ),
          );
          if (reduced) return content;
          return AnimatedSize(
            duration: const Duration(milliseconds: 600),
            curve: voiceCurve,
            alignment: Alignment.topCenter,
            child: content,
          );
        },
      ),
    );
  }

  Widget _idleComposer(BuildContext context) {
    final hintStyle = TextStyle(
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColors.muted
          : const Color(0xFF737780),
      fontSize: 14,
      fontWeight: AppTypography.regular,
      letterSpacing: 0,
      height: 1.4,
    );
    final keyboardShown =
        View.of(context).viewInsets.bottom > 0 ||
        MediaQuery.viewInsetsOf(context).bottom > 0;
    final lines = widget.compact ? (keyboardShown ? 1 : 2) : 4;
    final field = usesNativePresentation && widget.hintOverride != null
        ? CupertinoTextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            onChanged: widget.onChanged,
            placeholder: widget.hintOverride,
            placeholderStyle: hintStyle,
            decoration: null,
            style: TextStyle(
              fontFamily: 'CupertinoSystemText',
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            minLines: 1,
            maxLines: lines,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            onTapOutside: (_) => widget.focusNode.unfocus(),
          )
        : TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            onChanged: widget.onChanged,
            minLines: 1,
            maxLines: lines,
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
            onTapOutside: (_) => widget.focusNode.unfocus(),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: AppTypography.regular,
              letterSpacing: 0,
              height: 1.4,
            ),
            decoration: InputDecoration(
              hintText:
                  widget.hintOverride ??
                  (!_showHint
                      ? (widget.compact
                            ? 'Ask FindEZ…'
                            : 'Describe your inventory…')
                      : null),
              hint: !_showHint
                  ? null
                  : Semantics(
                      label: widget.compact
                          ? 'Ask FindEZ'
                          : 'Describe your inventory',
                      child: ExcludeSemantics(
                        child: AnimatedBuilder(
                          animation: _typing,
                          builder: (context, _) => DefaultTextStyle(
                            style: hintStyle,
                            child: SmoothTypingHint(
                              text: _ideas[_idea],
                              visibleCharacters:
                                  _typing.value * _ideas[_idea].length,
                            ),
                          ),
                        ),
                      ),
                    ),
              hintMaxLines: widget.hintOverride == null ? 1 : 2,
              hintStyle: hintStyle,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          );
    return _ComposerSurface(
      conversation: widget.conversation,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.voiceSession?.errorText != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  widget.voiceSession!.errorText!,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.sourceChips != null) ...[
              widget.sourceChips!,
              const SizedBox(height: 8),
            ],
            if (widget.listening)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  widget.voiceTranscript.isEmpty
                      ? 'Listening... Release to send'
                      : widget.voiceTranscript,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            Row(
              children: [
                if (usesNativePresentation && widget.onAttach != null)
                  SizedBox.square(
                    dimension: 44,
                    key: widget.attachmentKey,
                    child: NativeToolbarButton(
                      symbol: widget.menuOpen ? 'xmark' : 'plus',
                      label: widget.menuOpen
                          ? 'Close attachment menu'
                          : 'Capture or attach',
                      onPressed: widget.onAttach,
                    ),
                  )
                else
                  IconButton(
                    key: widget.attachmentKey,
                    tooltip: widget.menuOpen
                        ? 'Close attachment menu'
                        : 'Capture or attach',
                    onPressed: widget.onAttach,
                    icon: Icon(
                      widget.menuOpen
                          ? CupertinoIcons.xmark
                          : CupertinoIcons.plus,
                      size: 19,
                    ),
                  ),
                Expanded(child: field),
                if (widget.onFirstCamera != null)
                  TrialCameraPulse(
                    child: IconButton(
                      tooltip: 'Snap a shelf',
                      onPressed: widget.onFirstCamera,
                      style: IconButton.styleFrom(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.onSurface,
                        foregroundColor: Theme.of(context).colorScheme.surface,
                      ),
                      icon: const Icon(Icons.camera_alt_outlined, size: 20),
                    ),
                  )
                else if (widget.onCamera != null)
                  IconButton(
                    tooltip: 'Attach camera photo',
                    onPressed: widget.busy || widget.onStop != null
                        ? null
                        : widget.onCamera,
                    icon: const Icon(CupertinoIcons.camera, size: 20),
                  ),
                if (widget.focusNode.hasFocus)
                  IconButton(
                    tooltip: 'Hide keyboard',
                    onPressed: widget.focusNode.unfocus,
                    icon: const Icon(Icons.keyboard_hide_outlined, size: 21),
                  ),
                if (widget.onSend == null &&
                    !widget.busy &&
                    widget.onStop == null)
                  Tooltip(
                    message: widget.listening
                        ? 'Send voice message'
                        : 'Tap to speak',
                    triggerMode: TooltipTriggerMode.manual,
                    child: Listener(
                      onPointerDown: (event) => _voicePointer = event.pointer,
                      child: GestureDetector(
                        onLongPressStart: widget.onVoiceStart == null
                            ? null
                            : (_) {
                                _holdingVoice = true;
                                widget.onVoiceStart!();
                              },
                        onLongPressEnd:
                            widget.voiceSession != null ||
                                widget.onVoiceEnd == null
                            ? null
                            : (_) => widget.onVoiceEnd!(),
                        child: IconButton(
                          onPressed: widget.onVoice,
                          icon: Icon(
                            widget.listening
                                ? CupertinoIcons.mic_fill
                                : CupertinoIcons.waveform,
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (widget.onSend != null ||
                    widget.busy ||
                    widget.onStop != null) ...[
                  IconButton.filled(
                    tooltip: widget.onStop != null
                        ? 'Stop response'
                        : 'Send message',
                    onPressed: widget.onStop ?? widget.onSend,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      backgroundColor: widget.conversation
                          ? ChatPalette.of(context).ink
                          : widget.onStop == null &&
                                widget.controller.text.trim().isNotEmpty
                          ? (Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xff8c9cf0)
                                : const Color(0xff4257c9))
                          : Theme.of(context).colorScheme.onSurface,
                      foregroundColor: Theme.of(context).colorScheme.surface,
                      disabledBackgroundColor: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: .06),
                    ),
                    icon: widget.conversation && widget.onStop != null
                        ? const Icon(CupertinoIcons.stop_fill, size: 18)
                        : widget.busy || widget.onStop != null
                        ? SizedBox(
                            width: 19,
                            height: 19,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: widget.onStop != null
                                      ? Theme.of(context).colorScheme.surface
                                      : null,
                                ),
                                if (widget.onStop != null)
                                  const Icon(CupertinoIcons.stop_fill, size: 8),
                              ],
                            ),
                          )
                        : const Icon(CupertinoIcons.arrow_up),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A flat frosted writing surface, without the bevel used on floating controls.
class _ComposerSurface extends StatelessWidget {
  const _ComposerSurface({
    super.key,
    required this.child,
    this.active = false,
    this.conversation = false,
  });
  final bool active, conversation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (conversation) {
      return Container(
        constraints: const BoxConstraints(minHeight: 56),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ChatPalette.of(context).card,
          borderRadius: BorderRadius.circular(28),
        ),
        child: child,
      );
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);
    final radius = BorderRadius.all(Radius.circular(active ? 26 : 28));
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? AppColors.composer : AppTheme.lightSurface,
        boxShadow: active && !dark
            ? [
                const BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 30,
                  offset: Offset(0, 10),
                ),
              ]
            : null,
        borderRadius: radius,
        border: Border.all(
          color: !dark
              ? AppTheme.controlBorder(context)
              : active
              ? const Color(0xFF3A3A3C)
              : Colors.white.withValues(alpha: highContrast ? .45 : .07),
          width: !dark || active ? 1 : .5,
        ),
      ),
      child: child,
    );
    if (active || dark) return surface;
    return ClipRRect(
      borderRadius: radius,
      child: highContrast || active
          ? surface
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: surface,
            ),
    );
  }
}

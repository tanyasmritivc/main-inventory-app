import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/findez_wordmark.dart';
import 'auth_photo_carousel.dart';

enum EmailOption { login, register, reset }

class AuthPhotoLanding extends StatefulWidget {
  const AuthPhotoLanding({
    super.key,
    required this.googleIcon,
    required this.google,
    required this.apple,
    required this.email,
    required this.terms,
    required this.privacy,
    this.busy,
    this.error,
  });
  final Widget googleIcon;
  final VoidCallback google, apple, terms, privacy;
  final ValueChanged<EmailOption> email;
  final String? busy, error;

  @override
  State<AuthPhotoLanding> createState() => _AuthPhotoLandingState();
}

class _AuthPhotoLandingState extends State<AuthPhotoLanding> {
  late final _terms = TapGestureRecognizer()..onTap = () => widget.terms();
  late final _privacy = TapGestureRecognizer()..onTap = () => widget.privacy();

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  Future<void> _options() async {
    final choice = await showCupertinoModalPopup<EmailOption>(
      context: context,
      builder: (sheet) => CupertinoTheme(
        data: const CupertinoThemeData(brightness: Brightness.dark),
        child: CupertinoActionSheet(
          actions: [
            for (final entry in const {
              EmailOption.login: 'Continue with Email',
              EmailOption.register: 'Create account with Email',
              EmailOption.reset: 'Forgot password?',
            }.entries)
              CupertinoActionSheetAction(
                key: entry.key == EmailOption.login
                    ? const Key('auth-email-option')
                    : null,
                onPressed: () => Navigator.pop(sheet, entry.key),
                child: Text(entry.value),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(sheet),
            child: const Text('Cancel'),
          ),
        ),
      ),
    );
    if (mounted && choice != null) widget.email(choice);
  }

  static const secondary = Color(0xffb5b5bb);
  static const body = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 15,
    height: 1.45,
    color: secondary,
  );
  static const button = TextStyle(
    fontFamily: 'CupertinoSystemText',
    fontSize: 18,
    fontWeight: FontWeight.w400,
  );
  static const link = TextStyle(
    color: Color(0xffd2d2d6),
    decoration: TextDecoration.underline,
  );

  Widget _headline(BuildContext context) {
    const style = TextStyle(
      fontFamily: 'CupertinoSystemDisplay',
      fontSize: 30,
      fontWeight: FontWeight.w400,
      color: Colors.white,
    );
    // Keep the longest word intact on narrow screens at accessibility sizes.
    final word = TextPainter(
      text: TextSpan(
        text: 'inventory.',
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
    )..layout();
    final maxScale = (MediaQuery.sizeOf(context).width - 56) / word.width;
    word.dispose();
    return Semantics(
      header: true,
      child: Text.rich(
        const TextSpan(
          text: 'Talk to your inventory',
          children: [
            TextSpan(
              text: '.',
              style: TextStyle(color: Color(0xff9aa8fb)),
            ),
          ],
        ),
        textScaler: MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: maxScale),
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }

  Widget _provider(String name, Widget icon, VoidCallback action) {
    final loading = widget.busy == name.toLowerCase();
    return Semantics(
      button: true,
      onTap: widget.busy == null ? action : null,
      enabled: widget.busy == null,
      label: loading ? 'Signing in with $name' : 'Continue with $name',
      child: ExcludeSemantics(
        child: TextButton(
          onPressed: widget.busy == null ? action : null,
          style: TextButton.styleFrom(
            backgroundColor: const Color(0xfff5f5f6),
            foregroundColor: authBackground,
            disabledForegroundColor: authBackground,
            textStyle: button,
            minimumSize: const Size(0, 46),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                const CupertinoActivityIndicator(color: authBackground)
              else
                icon,
              const SizedBox(width: 7),
              Flexible(child: Text(name)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final google = _provider('Google', widget.googleIcon, widget.google);
    final apple = _provider(
      'Apple',
      const Icon(Icons.apple, size: 23),
      widget.apple,
    );
    final stacked =
        MediaQuery.textScalerOf(context).scale(18) * 4 + 46 >
        (MediaQuery.sizeOf(context).width - 56) / 2;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: authBackground,
        body: LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: bounds.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.passthrough,
                        children: [
                          SizedBox(
                            height: MediaQuery.paddingOf(context).top + 80,
                            width: double.infinity,
                          ),
                          const Positioned.fill(child: AuthPhotoCarousel()),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                      child: Column(
                        children: [
                          const Opacity(
                            opacity: .8,
                            child: FindEZWordmark(width: 94),
                          ),
                          const SizedBox(height: 10),
                          _headline(context),
                          const SizedBox(height: 6),
                          const Text(
                            "Scan a shelf or add items, then ask what you have, where it is, and what's running low.",
                            textAlign: TextAlign.center,
                            style: body,
                          ),
                          const SizedBox(height: 22),
                          if (stacked)
                            Column(
                              children: [
                                google,
                                const SizedBox(height: 8),
                                apple,
                              ],
                            )
                          else
                            Row(
                              children: [
                                Expanded(child: google),
                                const SizedBox(width: 8),
                                Expanded(child: apple),
                              ],
                            ),
                          if (widget.error != null)
                            Semantics(
                              liveRegion: true,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  widget.error!,
                                  textAlign: TextAlign.center,
                                  style: body,
                                ),
                              ),
                            ),
                          TextButton(
                            key: const Key('auth-more-options'),
                            onPressed: widget.busy == null ? _options : null,
                            child: const Text(
                              'More options',
                              style: TextStyle(
                                fontFamily: 'CupertinoSystemText',
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Text.rich(
                            TextSpan(
                              text: 'By continuing, you agree to our ',
                              children: [
                                TextSpan(
                                  text: 'Terms of Service',
                                  style: link,
                                  recognizer: _terms,
                                ),
                                const TextSpan(text: ' and acknowledge our '),
                                TextSpan(
                                  text: 'Privacy Policy',
                                  style: link,
                                  recognizer: _privacy,
                                ),
                                const TextSpan(text: '.'),
                              ],
                            ),
                            textAlign: TextAlign.center,
                            style: body.copyWith(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

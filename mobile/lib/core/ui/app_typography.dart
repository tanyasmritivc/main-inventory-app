import 'package:flutter/cupertino.dart' show CupertinoTheme;
import 'package:flutter/material.dart';

/// Native iOS SF Pro (Flutter's Apple system-font alias) for every app surface.
/// One weight policy for app text, framework controls and editable text.
/// Weights stay light regardless of OS Bold Text. Other
/// accessibility preferences and text scaling stay intact.
class AppTypography extends StatelessWidget {
  const AppTypography({super.key, required this.child});

  final Widget child;

  /// Flutter's proxies resolve to Apple's installed SF Pro optical faces.
  /// UIKit uses the display face for larger type; neither face is bundled.
  static String systemFont(double? size) =>
      (size ?? 17) >= 20 ? 'CupertinoSystemDisplay' : 'CupertinoSystemText';

  static const weight = FontWeight.w300;

  static TextStyle styleOf(BuildContext context, TextStyle? style) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return (style ?? const TextStyle()).copyWith(
      fontWeight: weight,
      fontFamily: systemFont(effective.fontSize),
      letterSpacing: 0,
    );
  }

  static TextStyle bodyStyleOf(BuildContext context, [TextStyle? style]) =>
      styleOf(context, style);

  static ThemeData applyTo(ThemeData theme) {
    TextStyle? adapt(TextStyle? style) => style?.copyWith(
      fontWeight: weight,
      fontFamily: systemFont(style.fontSize),
      letterSpacing: 0,
    );
    TextTheme textTheme(TextTheme text) => TextTheme(
      displayLarge: adapt(text.displayLarge),
      displayMedium: adapt(text.displayMedium),
      displaySmall: adapt(text.displaySmall),
      headlineLarge: adapt(text.headlineLarge),
      headlineMedium: adapt(text.headlineMedium),
      headlineSmall: adapt(text.headlineSmall),
      titleLarge: adapt(text.titleLarge),
      titleMedium: adapt(text.titleMedium),
      titleSmall: adapt(text.titleSmall),
      bodyLarge: adapt(text.bodyLarge),
      bodyMedium: adapt(text.bodyMedium),
      bodySmall: adapt(text.bodySmall),
      labelLarge: adapt(text.labelLarge),
      labelMedium: adapt(text.labelMedium),
      labelSmall: adapt(text.labelSmall),
    );
    ButtonStyle? buttonStyle(ButtonStyle? style) => style?.copyWith(
      textStyle: WidgetStateProperty.resolveWith(
        (states) => adapt(style.textStyle?.resolve(states)),
      ),
    );
    final cupertino = MaterialBasedCupertinoThemeData(materialTheme: theme);
    final cupertinoText = cupertino.textTheme;
    final input = theme.inputDecorationTheme;
    return theme.copyWith(
      cupertinoOverrideTheme: cupertino.copyWith(
        textTheme: cupertinoText.copyWith(
          textStyle: adapt(cupertinoText.textStyle),
          actionTextStyle: adapt(cupertinoText.actionTextStyle),
          actionSmallTextStyle: adapt(cupertinoText.actionSmallTextStyle),
          tabLabelTextStyle: adapt(cupertinoText.tabLabelTextStyle),
          navTitleTextStyle: adapt(cupertinoText.navTitleTextStyle),
          navLargeTitleTextStyle: adapt(cupertinoText.navLargeTitleTextStyle),
          navActionTextStyle: adapt(cupertinoText.navActionTextStyle),
          pickerTextStyle: adapt(cupertinoText.pickerTextStyle),
          dateTimePickerTextStyle: adapt(cupertinoText.dateTimePickerTextStyle),
        ),
      ),
      textTheme: textTheme(theme.textTheme),
      filledButtonTheme: FilledButtonThemeData(
        style: buttonStyle(theme.filledButtonTheme.style),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: buttonStyle(theme.elevatedButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: buttonStyle(theme.outlinedButtonTheme.style),
      ),
      textButtonTheme: TextButtonThemeData(
        style: buttonStyle(theme.textButtonTheme.style),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: buttonStyle(theme.segmentedButtonTheme.style),
      ),
      floatingActionButtonTheme: theme.floatingActionButtonTheme.copyWith(
        extendedTextStyle: adapt(
          theme.floatingActionButtonTheme.extendedTextStyle,
        ),
      ),
      primaryTextTheme: textTheme(theme.primaryTextTheme),
      appBarTheme: theme.appBarTheme.copyWith(
        titleTextStyle: adapt(theme.appBarTheme.titleTextStyle),
        toolbarTextStyle: adapt(theme.appBarTheme.toolbarTextStyle),
      ),
      inputDecorationTheme: input.copyWith(
        labelStyle: adapt(input.labelStyle),
        floatingLabelStyle: adapt(input.floatingLabelStyle),
        helperStyle: adapt(input.helperStyle),
        hintStyle: adapt(input.hintStyle),
        errorStyle: adapt(input.errorStyle),
        counterStyle: adapt(input.counterStyle),
        prefixStyle: adapt(input.prefixStyle),
        suffixStyle: adapt(input.suffixStyle),
      ),
      dialogTheme: theme.dialogTheme.copyWith(
        titleTextStyle: adapt(theme.dialogTheme.titleTextStyle),
        contentTextStyle: adapt(theme.dialogTheme.contentTextStyle),
      ),
      listTileTheme: theme.listTileTheme.copyWith(
        titleTextStyle: adapt(theme.listTileTheme.titleTextStyle),
        subtitleTextStyle: adapt(theme.listTileTheme.subtitleTextStyle),
        leadingAndTrailingTextStyle: adapt(
          theme.listTileTheme.leadingAndTrailingTextStyle,
        ),
      ),
      snackBarTheme: theme.snackBarTheme.copyWith(
        contentTextStyle: adapt(theme.snackBarTheme.contentTextStyle),
      ),
      popupMenuTheme: theme.popupMenuTheme.copyWith(
        textStyle: adapt(theme.popupMenuTheme.textStyle),
      ),
      tabBarTheme: theme.tabBarTheme.copyWith(
        labelStyle: adapt(theme.tabBarTheme.labelStyle),
        unselectedLabelStyle: adapt(theme.tabBarTheme.unselectedLabelStyle),
      ),
      chipTheme: theme.chipTheme.copyWith(
        labelStyle: adapt(theme.chipTheme.labelStyle),
        secondaryLabelStyle: adapt(theme.chipTheme.secondaryLabelStyle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = applyTo(Theme.of(context));
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(boldText: false),
      child: Theme(
        data: theme,
        child: CupertinoTheme(
          data: MaterialBasedCupertinoThemeData(materialTheme: theme),
          child: child,
        ),
      ),
    );
  }
}

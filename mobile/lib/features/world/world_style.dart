import '../../core/app_theme.dart';
import 'package:flutter/material.dart';
import '../../core/ui/app_typography.dart';

/// A local visual theme; scoped inventory routes and API contracts are unchanged.
class WorldStyle extends StatelessWidget {
  const WorldStyle({super.key, required this.child, this.ambient = true});
  final Widget child;
  final bool ambient;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFF5F5F6) : const Color(0xff0b0b0c);
    final muted = dark ? const Color(0xFFA8A8A8) : AppTheme.lightTextSecondary;
    TextStyle text(
      double size, {
      FontWeight weight = FontWeight.w400,
      bool secondary = false,
    }) => TextStyle(
      fontFamily: AppTypography.systemFont(size),
      fontSize: size,
      fontWeight: weight,
      letterSpacing: 0,
      height: 1.35,
      color: secondary ? muted : ink,
    );
    final title = text(32, weight: FontWeight.w700).copyWith(
      fontFamily: 'CupertinoSystemDisplay',
      letterSpacing: -0.96,
      height: 1.15,
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(
        color: dark
            ? ink.withValues(alpha: .10)
            : AppTheme.controlBorder(context),
        width: dark ? .7 : 1,
      ),
    );
    return AppTypography(
      child: Theme(
        data: theme.copyWith(
          scaffoldBackgroundColor: dark
              ? const Color(0xff0e0e10)
              : const Color(0xfff2f2f4),
          cardTheme: CardThemeData(
            color: dark ? const Color(0xff1c1c1f) : Colors.white,
            elevation: dark ? 0 : 1,
            shadowColor: Colors.black12,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: ink.withValues(alpha: .07)),
            ),
          ),
          textSelectionTheme: TextSelectionThemeData(
            cursorColor: dark
                ? const Color(0xff8c9cf0)
                : const Color(0xff4257c9),
          ),
          textTheme: theme.textTheme.copyWith(
            headlineLarge: title,
            headlineMedium: title.copyWith(fontSize: 26),
            titleLarge: text(20, weight: FontWeight.w400),
            titleMedium: text(17, weight: FontWeight.w400),
            titleSmall: text(15, weight: FontWeight.w400),
            bodyLarge: text(16),
            bodyMedium: text(15),
            bodySmall: text(13, secondary: true),
            labelLarge: text(15, weight: FontWeight.w400),
          ),
          iconTheme: IconThemeData(color: ink, size: 22),
          listTileTheme: ListTileThemeData(
            titleTextStyle: text(16),
            subtitleTextStyle: text(13, secondary: true),
            iconColor: muted,
            minVerticalPadding: 12,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          inputDecorationTheme: theme.inputDecorationTheme.copyWith(
            hintStyle: text(16, secondary: true),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(borderSide: BorderSide(color: ink)),
            fillColor: dark
                ? ink.withValues(alpha: .035)
                : AppTheme.lightSurface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 14,
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: ink,
              textStyle: text(15),
              minimumSize: const Size(44, 44),
              shape: const StadiumBorder(),
            ),
          ),
          popupMenuTheme: PopupMenuThemeData(
            color: dark ? const Color(0xFF262626) : AppTheme.lightSurface,
            surfaceTintColor: Colors.transparent,
            textStyle: text(16),
            elevation: 12,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          bottomSheetTheme: theme.bottomSheetTheme.copyWith(
            backgroundColor: dark
                ? const Color(0xFF262626)
                : AppTheme.lightSurface,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
          ),
          dividerTheme: DividerThemeData(
            color: dark ? ink.withValues(alpha: .09) : AppTheme.border(context),
            thickness: dark ? .5 : 1,
            space: 24,
          ),
        ),
        child: ColoredBox(
          color: dark ? const Color(0xff0e0e10) : const Color(0xfff2f2f4),
          child: child,
        ),
      ),
    );
  }
}

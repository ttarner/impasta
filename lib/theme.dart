import 'package:flutter/material.dart';
import 'consts.dart';

ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: primaryColor,
    onPrimary: secondaryColor,
    secondary: primaryColor,
    onSecondary: secondaryColor,
    surface: secondaryColor,
    onSurface: primaryTextColor,
    onSurfaceVariant: secondaryTextColor,
    outline: secondaryTextColor,
    outlineVariant: lineColor,
    error: dangerColor,
    onError: secondaryColor,
  );
  const buttonText = TextStyle(
    fontFamily: textFontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
  );
  final buttonShape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: textFontFamily,
    scaffoldBackgroundColor: secondaryColor,
    dividerTheme: const DividerThemeData(color: lineColor, space: 1),
    iconTheme: const IconThemeData(color: primaryTextColor),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: secondaryColor,
      labelStyle: const TextStyle(color: secondaryTextColor),
      suffixStyle: const TextStyle(color: secondaryTextColor, fontSize: 17),
      // Underline borders keep the floating label inside the filled field.
      border: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surfaceColor,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: secondaryTextColor,
      constraints: BoxConstraints(maxWidth: 520),
    ),
    dialogTheme: DialogTheme(
      backgroundColor: surfaceColor,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: const TextStyle(
        fontFamily: textFontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: primaryTextColor,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surfaceColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: primaryTextColor,
      contentTextStyle: const TextStyle(
        fontFamily: textFontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: secondaryColor,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

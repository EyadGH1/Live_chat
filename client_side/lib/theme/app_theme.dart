import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: AppPrimaryColor,
    scaffoldBackgroundColor: Colors.white,

    colorScheme: ColorScheme.light(
      primary: AppPrimaryColor,
      secondary: AppSuccessColor,
      error: AppErrorColor,
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: AppPrimaryColor,
      foregroundColor: Colors.black,
    ),
  );

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: AppPrimaryColor,
    scaffoldBackgroundColor: AppDarkBackground,

    colorScheme: ColorScheme.dark(
      primary: AppPrimaryColor,
      secondary: AppSuccessColor,
      error: AppErrorColor,
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: AppDarkBackground,
      foregroundColor: Colors.white,
    ),
  );
}

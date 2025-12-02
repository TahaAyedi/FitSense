import 'package:flutter/material.dart';

// App-wide state holders used for simple locale and theme toggling.
// These are lightweight ValueNotifiers so widgets can listen and rebuild.
final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('en'));
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.dark);

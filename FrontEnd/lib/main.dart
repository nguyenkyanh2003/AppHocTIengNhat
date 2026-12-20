import 'package:flutter/material.dart';

import './app/app.dart';
import './app/theme/app_fonts.dart';
import './app/theme/theme_provider.dart';
import './core/network/api_client.dart';

export './app/app.dart' show MyApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  useBundledFonts();
  final theme = ThemeProvider.loadSaved();
  await ApiClient().init();
  runApp(MyApp(initialThemeMode: await theme));
}

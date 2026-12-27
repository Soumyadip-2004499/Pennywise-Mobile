import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'models/models.dart';
import 'screens/entrance_shell.dart';
import 'state/app_state.dart';
import 'theme/liquid_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final appState = AppState();
  await appState.init();

  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: const PennyWiseApp(),
    ),
  );
}

class PennyWiseApp extends StatelessWidget {
  const PennyWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themePref = context.select<AppState, ThemePreference>(
      (s) => s.settings.theme,
    );

    final themeMode = switch (themePref) {
      ThemePreference.light => ThemeMode.light,
      ThemePreference.dark => ThemeMode.dark,
      ThemePreference.system => ThemeMode.system,
    };

    return MaterialApp(
      title: 'PennyWise',
      debugShowCheckedModeBanner: false,
      theme: buildPennyLightTheme(),
      darkTheme: buildPennyDarkTheme(),
      themeMode: themeMode,
      themeAnimationDuration: Duration.zero,
      home: const EntranceShell(),
    );
  }
}

import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'models/models.dart';
import 'screens/shell.dart';
import 'state/app_state.dart';
import 'theme/kiwi_theme.dart';
import 'widgets/kiwi_logo.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KiwiTextBootstrap());
}

class KiwiTextBootstrap extends StatefulWidget {
  const KiwiTextBootstrap({super.key});

  @override
  State<KiwiTextBootstrap> createState() => _KiwiTextBootstrapState();
}

class _KiwiTextBootstrapState extends State<KiwiTextBootstrap> {
  late Future<AppState> _future;

  @override
  void initState() {
    super.initState();
    _future = AppState.load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppState>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return KiwiTextApp(state: snapshot.data!);
        }
        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Не удалось загрузить KiwiText\n${snapshot.error}',
                  ),
                ),
              ),
            ),
          );
        }
        return const _Splash();
      },
    );
  }
}

class KiwiTextApp extends StatelessWidget {
  const KiwiTextApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final s = state.settings;
          return MaterialApp(
            title: 'KiwiText',
            debugShowCheckedModeBanner: false,
            theme: KiwiTheme.build(s),
            darkTheme: KiwiTheme.build(
              AppSettings(
                style: s.style,
                dark: true,
                textScale: s.textScale,
                accentIndex: s.accentIndex,
                animations: s.animations,
                defaultNoteFont: s.defaultNoteFont,
                compactNav: s.compactNav,
                colorMeanings: s.colorMeanings,
              ),
            ),
            themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
            locale: const Locale('ru', 'RU'),
            supportedLocales: const [Locale('ru', 'RU'), Locale('en', 'US')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            builder: (context, child) {
              return SettingsThemeBridge(
                settings: state.settings,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const ShellScreen(),
          );
        },
      ),
    );
  }
}

/// Прокидывает настройки вниз без лишних зависимостей.
class SettingsThemeBridge extends InheritedWidget {
  const SettingsThemeBridge({
    super.key,
    required this.settings,
    required super.child,
  });

  final AppSettings settings;

  static AppSettings? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SettingsThemeBridge>()
      ?.settings;

  @override
  bool updateShouldNotify(SettingsThemeBridge old) =>
      old.settings.style != settings.style ||
      old.settings.dark != settings.dark ||
      old.settings.textScale != settings.textScale;
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0B100A);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KiwiLogo(height: 112),
              const SizedBox(height: 34),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: const Color(0xFFB7D97A).withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

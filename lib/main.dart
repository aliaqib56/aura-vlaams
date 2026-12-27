import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'state/aura_controller.dart';
import 'ui/screens/duolingo_path_screen.dart';
import 'ui/screens/live_coach_screen.dart';
import 'ui/screens/progress_settings_screen.dart';
import 'ui/screens/situations_hub_screen.dart';
import 'ui/theme/aura_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AuraVlaamsApp());
}

class AuraVlaamsApp extends StatefulWidget {
  const AuraVlaamsApp({super.key, this.controller});

  final AuraController? controller;

  @override
  State<AuraVlaamsApp> createState() => _AuraVlaamsAppState();
}

class _AuraVlaamsAppState extends State<AuraVlaamsApp> {
  late final AuraController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AuraController();
    _controller.initialize();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'AURA Vlaams',
          debugShowCheckedModeBanner: false,
          theme: AuraTheme.light(),
          darkTheme: AuraTheme.dark(),
          themeMode: _controller.darkMode ? ThemeMode.dark : ThemeMode.light,
          supportedLocales: const [
            Locale('nl', 'BE'),
            Locale('nl'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(_controller.textScaleFactor),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: Scaffold(
            appBar: AppBar(
              title: const Row(
                children: [
                  Icon(Icons.waves_rounded, color: AuraColors.auraTealDeep),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'AURA Vlaams',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton.icon(
                  onPressed: _controller.cycleTextScalePreset,
                  icon: const Icon(Icons.format_size_rounded, size: 20),
                  label: const Text(
                    'A+',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Wissel thema',
                  onPressed: _controller.toggleTheme,
                  icon: Icon(
                    _controller.darkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: IndexedStack(
                index: _controller.activeTabIndex,
                children: [
                  LiveCoachScreen(controller: _controller),
                  DuolingoPathScreen(controller: _controller),
                  SituationsHubScreen(controller: _controller),
                  ProgressSettingsScreen(controller: _controller),
                ],
              ),
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _controller.activeTabIndex,
              onDestinationSelected: _controller.setTabIndex,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.mic_none_rounded),
                  selectedIcon: Icon(Icons.mic_rounded),
                  label: 'Praat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.route_outlined),
                  selectedIcon: Icon(Icons.route_rounded),
                  label: 'Leerpad',
                ),
                NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront_rounded),
                  label: 'Situaties',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profiel',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'state/aura_controller.dart';
import 'ui/screens/listening_lab_screen.dart';
import 'ui/screens/live_coach_screen.dart';
import 'ui/screens/progress_settings_screen.dart';
import 'ui/screens/scenarios_screen.dart';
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
  int _tabIndex = 0;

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
          home: Scaffold(
            appBar: AppBar(
              title: const Row(
                children: [
                  Icon(Icons.waves_rounded, color: AuraColors.auraTeal),
                  SizedBox(width: 8),
                  Text('AURA Vlaams'),
                ],
              ),
              actions: [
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
                index: _tabIndex,
                children: [
                  LiveCoachScreen(controller: _controller),
                  ScenariosScreen(controller: _controller),
                  ListeningLabScreen(controller: _controller),
                  ProgressSettingsScreen(controller: _controller),
                ],
              ),
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.mic_none_rounded),
                  selectedIcon: Icon(Icons.mic_rounded),
                  label: 'Spreek',
                ),
                NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront_rounded),
                  label: 'Situaties',
                ),
                NavigationDestination(
                  icon: Icon(Icons.hearing_outlined),
                  selectedIcon: Icon(Icons.hearing_rounded),
                  label: 'Kraak Code',
                ),
                NavigationDestination(
                  icon: Icon(Icons.insights_outlined),
                  selectedIcon: Icon(Icons.insights_rounded),
                  label: 'Aura',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

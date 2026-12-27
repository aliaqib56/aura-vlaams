import 'package:aura_vlaams/main.dart';
import 'package:aura_vlaams/state/aura_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpFrames(WidgetTester tester, {int count = 6}) async {
  for (int i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
    'AURA Vlaams v2 4-tab Duolingo + Siri + 70+ UI renders cleanly on 360x640',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AuraController();
      await tester.pumpWidget(AuraVlaamsApp(controller: controller));
      await _pumpFrames(tester);

      // Tab 1: Praat (Siri/Gemini Live Voice Coach)
      expect(find.text('AURA Vlaams'), findsWidgets);
      expect(find.text('Praat'), findsOneWidget);
      expect(find.text('SPREEK NU'), findsOneWidget);

      await tester.tap(find.text('Wat betekent goesting?'));
      await _pumpFrames(tester);
      expect(find.textContaining('goesting'), findsWidgets);

      // Tab 2: Leerpad (Duolingo Path + Interactive Lesson)
      await tester.tap(find.text('Leerpad'));
      await _pumpFrames(tester);
      expect(find.text('Groeten & Beleefdheid'), findsOneWidget);

      await tester.tap(find.text('Groeten & Beleefdheid'));
      await _pumpFrames(tester, count: 8);
      expect(find.text('LUISTER'), findsOneWidget);
      expect(find.text('TRAAG'), findsOneWidget);
      await tester.tap(find.text('Good day! How are you doing?'));
      await _pumpFrames(tester);
      await tester.tap(find.text('CONTROLEER'));
      await _pumpFrames(tester);
      expect(find.text('VOLGENDE'), findsOneWidget);

      await tester.pageBack();
      await _pumpFrames(tester, count: 8);

      // Tab 3: Situaties (Visual Boards + Quiz & Dictionary)
      await tester.tap(find.text('Situaties'));
      await _pumpFrames(tester);
      expect(find.text('De Weekmarkt'), findsOneWidget);
      await tester.tap(find.text('Quiz & Woordenboek'));
      await _pumpFrames(tester);
      expect(find.text('FSRS Quiz'), findsOneWidget);
      await tester.tap(find.text('Tussentaal'));
      await _pumpFrames(tester);
      expect(find.textContaining('Zachte Vlaamse G'), findsWidgets);

      // Tab 4: Profiel (70+ Readability + Voices)
      await tester.tap(find.text('Profiel'));
      await _pumpFrames(tester);
      expect(find.text('AURA Vlaams Voortgang'), findsOneWidget);
      expect(find.text('Extra 70+'), findsOneWidget);
      await tester.tap(find.text('Extra 70+'));
      await _pumpFrames(tester);

      // Ensure Extra 70+ (1.30x) scale still renders every tab cleanly without overflow
      await tester.tap(find.text('Praat'));
      await _pumpFrames(tester);
      await tester.tap(find.text('Situaties'));
      await _pumpFrames(tester);
    },
  );
}

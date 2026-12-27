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
  testWidgets('AURA Vlaams full 4-tab flow renders cleanly on 360x640 phone',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AuraController();
    await tester.pumpWidget(AuraVlaamsApp(controller: controller));
    await _pumpFrames(tester);

    // Tab 1: Spreek (Live Coach)
    expect(find.text('AURA Vlaams'), findsWidgets);
    expect(find.text('Spreek'), findsOneWidget);

    await tester.tap(find.text('Wat betekent goesting?'));
    await _pumpFrames(tester);
    expect(find.textContaining('goesting'), findsWidgets);

    // Tab 2: Situaties (Market & Hospital Visual Boards)
    await tester.tap(find.text('Situaties'));
    await _pumpFrames(tester);
    expect(find.text('De Weekmarkt'), findsOneWidget);
    expect(find.text('Het Ziekenhuis & Spoed'), findsOneWidget);

    await tester.tap(find.text('De Weekmarkt'));
    await _pumpFrames(tester, count: 8);
    expect(find.text('Patatten'), findsOneWidget);
    await tester.tap(find.text('Patatten'));
    await _pumpFrames(tester);
    expect(find.textContaining('Aardappelen'), findsWidgets);

    await tester.pageBack();
    await _pumpFrames(tester, count: 8);

    // Tab 3: Kraak Code (FSRS Quiz + Tussentaal Lab)
    await tester.tap(find.text('Kraak Code'));
    await _pumpFrames(tester);
    expect(find.text('FSRS Quiz'), findsOneWidget);
    expect(find.text('Tussentaal'), findsOneWidget);

    await tester.tap(find.text('Tussentaal'));
    await _pumpFrames(tester);
    expect(find.textContaining('Zachte Vlaamse G'), findsWidgets);

    // Tab 4: Aura (Progress Radar & Settings)
    await tester.tap(find.text('Aura'));
    await _pumpFrames(tester);
    expect(find.text('AURA Vlaams Voortgang'), findsOneWidget);
  });
}

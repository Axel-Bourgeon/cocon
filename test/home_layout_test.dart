import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cocon/core/settings.dart';
import 'package:cocon/home/home_page.dart';

void main() {
  testWidgets('accueil sans débordement sur un écran de téléphone', (tester) async {
    SharedPreferences.setMockInitialValues({
      'settings.nameA': 'Léa',
      'settings.nameB': 'Hugo',
      'settings.since': '2019-05-01',
      'settings.babyMode': 'born',
      'settings.birth': '2026-11-20',
      'settings.babyName': 'Rose',
    });
    final settings = await AppSettings.load();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: HomePage(settings: settings)));
    await tester.pumpAndSettle();

    expect(find.text('Léa & Hugo'), findsOneWidget);
    expect(find.textContaining('Ensemble depuis'), findsOneWidget);
    expect(find.textContaining('Rose a '), findsOneWidget);
    expect(find.text('HabitKit'), findsNothing); // masqué par défaut
    expect(find.text('Fourmis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bandeau Favoris', (tester) async {
    SharedPreferences.setMockInitialValues({'settings.favorites': <String>['des']});
    final settings = await AppSettings.load();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: HomePage(settings: settings)));
    await tester.pumpAndSettle();

    expect(find.text('Favoris'), findsOneWidget);
    expect(find.text('Cocon'), findsOneWidget);
    expect(find.textContaining('Ensemble depuis'), findsNothing);
    expect(find.text('Dés', skipOffstage: false), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

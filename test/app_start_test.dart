import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cocon/core/settings.dart';
import 'package:cocon/main.dart';

void main() {
  testWidgets('premier lancement : écran de bienvenue', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load();
    await tester.pumpWidget(CoconApp(settings));
    await tester.pumpAndSettle();
    expect(find.text('Je commence'), findsOneWidget);
    expect(find.text("J'ai reçu une invitation"), findsOneWidget);

    await tester.tap(find.text('Je commence'));
    await tester.pumpAndSettle();
    expect(find.text('Ton prénom'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lien d\'invitation : écran pour rejoindre', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load();
    await tester.pumpWidget(CoconApp(settings, invite: 'COCON1:abc'));
    await tester.pumpAndSettle();
    expect(find.text('Rejoindre notre espace'), findsOneWidget);
    expect(find.text('Scanner le QR code'), findsOneWidget);
  });

  testWidgets('configuration faite : accueil', (tester) async {
    SharedPreferences.setMockInitialValues({'setup.done': true, 'settings.nameA': 'Léa', 'settings.nameB': 'Hugo'});
    final settings = await AppSettings.load();
    await tester.pumpWidget(CoconApp(settings));
    await tester.pumpAndSettle();
    expect(find.text('Léa & Hugo'), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
  });
}

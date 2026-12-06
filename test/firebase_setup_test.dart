import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cocon/apps/registry.dart';
import 'package:cocon/core/settings.dart';
import 'package:cocon/couple/firebase_setup.dart';
import 'package:cocon/couple/pairing.dart';

void main() {
  final googleServices = jsonEncode({
    'project_info': {
      'project_number': '123456789012',
      'project_id': 'cocon-demo',
      'storage_bucket': 'cocon-demo.firebasestorage.app',
    },
    'client': [
      {
        'client_info': {
          'mobilesdk_app_id': '1:123456789012:android:aaaa',
          'android_client_info': {'package_name': 'com.autre.appli'},
        },
        'api_key': [
          {'current_key': 'CLE-AUTRE'},
        ],
      },
      {
        'client_info': {
          'mobilesdk_app_id': '1:123456789012:android:bbbb',
          'android_client_info': {'package_name': kAndroidPackage},
        },
        'api_key': [
          {'current_key': 'CLE-COCON'},
        ],
      },
    ],
  });

  test('lecture de google-services.json (appli Cocon choisie)', () {
    final o = FirebaseSetup.parseGoogleServices(googleServices);
    expect(o.projectId, 'cocon-demo');
    expect(o.apiKey, 'CLE-COCON');
    expect(o.appId, '1:123456789012:android:bbbb');
    expect(o.messagingSenderId, '123456789012');
    expect(o.storageBucket, 'cocon-demo.firebasestorage.app');
  });

  test('fichier invalide', () {
    expect(() => FirebaseSetup.parseGoogleServices('pas du json'), throwsFormatException);
    expect(() => FirebaseSetup.parseGoogleServices('{"a": 1}'), throwsFormatException);
  });

  test('invitation : aller-retour, même dans un lien', () {
    final o = FirebaseSetup.parseGoogleServices(googleServices);
    final text = Invite(options: o, code: 'ABCDE23456', from: 'a').encode();
    expect(text, startsWith(Invite.prefix));
    final back = Invite.decode('https://axel-bourgeon.github.io/cocon/#$text');
    expect(back.code, 'ABCDE23456');
    expect(back.from, 'a');
    expect(back.options.projectId, 'cocon-demo');
    expect(back.options.apiKey, 'CLE-COCON');
    expect(() => Invite.decode('bonjour'), throwsFormatException);
    expect(() => Invite.decode('${Invite.prefix}abc'), throwsFormatException);
  });

  test('modules masqués au départ selon la situation', () {
    expect(defaultHiddenTiles(BabyMode.none), containsAll(['habitkit', 'discord', 'agenda', 'bebe', kBabyBannerId]));
    expect(defaultHiddenTiles(BabyMode.born), containsAll(['contractions', 'valise']));
    expect(defaultHiddenTiles(BabyMode.born), isNot(contains('bebe')));
    expect(defaultHiddenTiles(BabyMode.expected), isNot(contains('contractions')));
  });

  test('prénoms des deux personnes', () {
    Person.setNames('Léa', '');
    expect(Person.a.label, 'Léa');
    expect(Person.b.label, 'Personne 2');
    expect(Person.b.other, Person.a);
    expect(Person.fromName('b'), Person.b);
    expect(Person.fromName('axel'), isNull);
  });

  test('Erreurs Firebase traduites', () {
    final notStarted = FirebaseAuthException(
        code: 'unknown', message: 'An internal error has occurred. [ CONFIGURATION_NOT_FOUND ]');
    expect(friendlyCloudError(notStarted), contains('étape 2'));
    final other = FirebaseAuthException(code: 'unknown', message: 'Quelque chose');
    expect(friendlyCloudError(other), contains('Quelque chose'));
  });
}

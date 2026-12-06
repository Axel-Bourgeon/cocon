import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Identifiant Android de l'appli (à donner dans la console Firebase).
const String kAndroidPackage = 'com.axelbourgeon.cocon';

/// Configuration Firebase choisie par le couple, gardée sur le téléphone.
///
/// Chaque couple utilise son propre projet Firebase (sur son compte Google) :
/// l'un importe le fichier google-services.json téléchargé depuis la console,
/// puis l'autre téléphone reçoit la configuration par le QR code
/// d'invitation. Ces valeurs ne sont pas secrètes : l'accès aux données est
/// protégé par les règles Firestore (firebase/firestore.rules).
class FirebaseSetup {
  FirebaseSetup._();

  static const String _kOptions = 'cloud.options';

  static FirebaseOptions? _options;

  static FirebaseOptions? get options => _options;

  /// À appeler au démarrage (et dans la tâche d'arrière-plan).
  static Future<void> load([SharedPreferences? prefs]) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final raw = p.getString(_kOptions);
    _options = raw == null ? null : optionsFromMap(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Future<void> save(FirebaseOptions options) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kOptions, jsonEncode(optionsToMap(options)));
    _options = options;
  }

  /// Oublie la configuration (il faudra redémarrer l'appli).
  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kOptions);
    _options = null;
  }

  static Map<String, String> optionsToMap(FirebaseOptions o) => {
        'k': o.apiKey,
        'i': o.appId,
        's': o.messagingSenderId,
        'p': o.projectId,
        if ((o.storageBucket ?? '').isNotEmpty) 'b': o.storageBucket!,
      };

  static FirebaseOptions optionsFromMap(Map<String, dynamic> m) {
    String need(String k) {
      final v = m[k];
      if (v is! String || v.isEmpty) throw const FormatException('Configuration Firebase incomplète');
      return v;
    }

    final bucket = m['b'];
    return FirebaseOptions(
      apiKey: need('k'),
      appId: need('i'),
      messagingSenderId: need('s'),
      projectId: need('p'),
      storageBucket: bucket is String && bucket.isNotEmpty ? bucket : null,
    );
  }

  /// Lit le contenu du fichier google-services.json de la console Firebase.
  static FirebaseOptions parseGoogleServices(String text) {
    final Object? data;
    try {
      data = jsonDecode(text);
    } on FormatException {
      throw const FormatException("Ce n'est pas un fichier google-services.json");
    }
    if (data is! Map<String, dynamic> || data['project_info'] is! Map || data['client'] is! List) {
      throw const FormatException("Ce n'est pas un fichier google-services.json");
    }
    final info = data['project_info'] as Map<String, dynamic>;
    final clients = (data['client'] as List).whereType<Map<String, dynamic>>().toList();
    if (clients.isEmpty) {
      throw const FormatException('Aucune appli Android dans ce fichier : ajoute-la dans la console Firebase');
    }
    String? package(Map<String, dynamic> c) =>
        ((c['client_info'] as Map?)?['android_client_info'] as Map?)?['package_name'] as String?;
    final client = clients.firstWhere((c) => package(c) == kAndroidPackage, orElse: () => clients.first);
    final keys = client['api_key'];
    String? apiKey;
    if (keys is List && keys.isNotEmpty && keys.first is Map) {
      final key = (keys.first as Map)['current_key'];
      if (key is String) apiKey = key;
    }
    final appId = (client['client_info'] as Map?)?['mobilesdk_app_id'] as String?;
    return optionsFromMap({
      'k': apiKey,
      'i': appId,
      's': '${info['project_number'] ?? ''}',
      'p': info['project_id'],
      'b': info['storage_bucket'],
    });
  }
}

/// Invitation à rejoindre l'espace du couple : configuration Firebase, code
/// de l'espace et identité de la personne qui invite. Transmise par QR code
/// ou par un texte à copier-coller.
class Invite {
  const Invite({required this.options, required this.code, required this.from});

  static const String prefix = 'COCON1:';

  final FirebaseOptions options;
  final String code;

  /// 'a' ou 'b' : la personne qui invite (l'autre téléphone sera l'autre).
  final String from;

  String encode() {
    final json = jsonEncode({...FirebaseSetup.optionsToMap(options), 'c': code, 'w': from});
    return prefix + base64Url.encode(utf8.encode(json)).replaceAll('=', '');
  }

  static Invite decode(String raw) {
    final text = raw.replaceAll(RegExp(r'\s'), '');
    final start = text.indexOf(prefix);
    if (start < 0) throw const FormatException("Ce n'est pas une invitation Cocon");
    var body = text.substring(start + prefix.length);
    body = body.padRight((body.length + 3) ~/ 4 * 4, '=');
    final Map<String, dynamic> m;
    try {
      m = jsonDecode(utf8.decode(base64Url.decode(body))) as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('Invitation abîmée : recopie-la en entier');
    }
    final code = m['c'], from = m['w'];
    if (code is! String || code.isEmpty || (from != 'a' && from != 'b')) {
      throw const FormatException('Invitation incomplète');
    }
    return Invite(options: FirebaseSetup.optionsFromMap(m), code: code, from: from as String);
  }
}

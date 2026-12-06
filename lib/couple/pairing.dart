import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/settings.dart';
import 'backup.dart';
import 'cloud.dart';
import 'firebase_setup.dart';
import 'notifier.dart';

/// Adresse de la version web (iPhone, ou Android sans l'APK).
const String kWebAppUrl = 'https://axel-bourgeon.github.io/cocon/';

/// Guide de création du projet Firebase.
const String kGuideUrl = 'https://github.com/Axel-Bourgeon/cocon/blob/main/GUIDE.md';

/// Lien d'invitation : la version web s'ouvre directement dessus (le QR code
/// peut donc être scanné avec l'appareil photo d'un iPhone).
String inviteLink(Invite invite) => '$kWebAppUrl#${invite.encode()}';

/// Message compréhensible pour une erreur de mise en route de Firebase.
String friendlyCloudError(Object e) {
  if (e is CoupleException || e is FormatException) {
    return e is FormatException ? e.message : '$e';
  }
  if (e is TimeoutException) {
    return 'Firebase ne répond pas : vérifie la connexion internet, et que la base Firestore est bien créée (étape 3 du guide).';
  }
  if (e is FirebaseAuthException) {
    final msg = (e.message ?? '').toUpperCase();
    if (e.code == 'operation-not-allowed' ||
        e.code == 'admin-restricted-operation' ||
        msg.contains('CONFIGURATION_NOT_FOUND') ||
        msg.contains('OPERATION_NOT_ALLOWED') ||
        msg.contains('ADMIN_ONLY_OPERATION')) {
      return 'L\'authentification Firebase n\'est pas activée : dans la console, '
          'ouvre Authentication, clique sur « Commencer », puis active « Anonyme » '
          'et enregistre (étape 2 du guide). Réessaie ensuite.';
    }
    if (e.code.contains('api-key') || msg.contains('API KEY') || msg.contains('API_KEY')) {
      return 'Clé Firebase refusée : réimporte le fichier google-services.json '
          'téléchargé à l\'étape 5 du guide.';
    }
    if (e.code == 'network-request-failed' || msg.contains('NETWORK')) {
      return 'Firebase injoignable : vérifie la connexion internet.';
    }
    return 'Connexion à Firebase impossible (${e.code}) : ${e.message ?? ''}';
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') {
      return 'Firebase refuse l\'accès : les règles Firestore ne sont pas publiées (étape 4 du guide), ou le code est inconnu.';
    }
    if (e.code == 'not-found' || e.code == 'failed-precondition') {
      return 'La base Firestore n\'existe pas encore (étape 3 du guide).';
    }
    if (e.code == 'unavailable') return 'Firebase injoignable : vérifie la connexion internet.';
    return 'Erreur Firebase (${e.code}) : ${e.message ?? ''}';
  }
  return '$e';
}

Future<T> _timed<T>(Future<T> f) => f.timeout(const Duration(seconds: 25));

/// Crée l'espace du couple avec ce projet Firebase. Ce téléphone devient la
/// personne A.
Future<void> createSpace(AppSettings settings, FirebaseOptions options) async {
  await _useOptions(options);
  final cloud = (await _timed(CoupleCloud.instance()))!;
  await settings.setMe(Person.a);
  await _timed(cloud.create(settings.profile));
  cloud.syncProfile(settings);
  CoupleNotifier.start(settings).catchError((Object _) {});
}

/// Rejoint l'espace de l'invitation. Ce téléphone devient l'autre personne.
Future<void> acceptInvite(AppSettings settings, Invite invite) async {
  await _useOptions(invite.options);
  final cloud = (await _timed(CoupleCloud.instance()))!;
  await _timed(cloud.join(invite.code));
  final me = Person.fromName(invite.from)!.other;
  await settings.setMe(me);
  final profile = await _timed(cloud.readProfile());
  if (profile != null) await settings.setProfile(profile, edited: false);
  // Téléphone réinstallé : on récupère ses réglages et stats.
  try {
    if (await LocalBackup.restore(cloud, me.name)) await settings.reload();
  } catch (_) {}
  cloud.syncProfile(settings);
  CoupleNotifier.start(settings).catchError((Object _) {});
}

Future<void> _useOptions(FirebaseOptions options) async {
  if (Firebase.apps.isNotEmpty && Firebase.app().options.projectId != options.projectId) {
    throw const CoupleException("Un autre projet Firebase est déjà chargé : ferme complètement l'appli, rouvre-la et recommence.");
  }
  await FirebaseSetup.save(options);
}

/// Écran « Relier nos téléphones » : créer l'espace (fichier Firebase) ou
/// rejoindre celui de l'autre (QR code / invitation). [onDone] est appelé
/// une fois le téléphone relié.
class PairingPanel extends StatefulWidget {
  const PairingPanel({
    super.key,
    required this.settings,
    required this.onDone,
    this.initialInvite,
    this.showJoin = true,
    this.showCreate = true,
  });

  final AppSettings settings;
  final VoidCallback onDone;
  final String? initialInvite;
  final bool showJoin;
  final bool showCreate;

  @override
  State<PairingPanel> createState() => _PairingPanelState();
}

class _PairingPanelState extends State<PairingPanel> {
  bool _busy = false;
  String? _error;
  late final TextEditingController _invite = TextEditingController(text: widget.initialInvite ?? '');
  final TextEditingController _json = TextEditingController();
  bool _showJson = false;

  @override
  void dispose() {
    _invite.dispose();
    _json.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) widget.onDone();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyCloudError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFile() async {
    final file = await FilePicker.pickFile();
    if (file == null) return;
    final bytes = await file.readAsBytes();
    await _create(utf8.decode(bytes, allowMalformed: true));
  }

  Future<void> _create(String json) => _run(() async {
        final options = FirebaseSetup.parseGoogleServices(json);
        await createSpace(widget.settings, options);
      });

  Future<void> _join(String text) => _run(() async {
        await acceptInvite(widget.settings, Invite.decode(text));
      });

  Future<void> _scan() async {
    final value = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const _ScanPage()),
    );
    if (value != null) await _join(value);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) setState(() => _invite.text = data!.text!);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AbsorbPointer(
      absorbing: _busy,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_busy) const LinearProgressIndicator(),
        if (_error != null)
          Card(
            color: scheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(_error!, style: TextStyle(color: scheme.onErrorContainer)),
            ),
          ),
        const SizedBox(height: 8),
        if (widget.showJoin) Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text("L'autre a déjà tout configuré", style: text.titleMedium),
              const SizedBox(height: 4),
              const Text("Scanne le QR code affiché sur son téléphone (Réglages → Notre espace), ou colle l'invitation qu'il ou elle t'a envoyée."),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _scan,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scanner le QR code'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _invite,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: 'Invitation (COCON1:…)',
                  suffixIcon: IconButton(tooltip: 'Coller', icon: const Icon(Icons.content_paste), onPressed: _paste),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: () => _join(_invite.text),
                child: const Text('Rejoindre'),
              ),
            ]),
          ),
        ),
        if (widget.showJoin && widget.showCreate) const SizedBox(height: 12),
        if (widget.showCreate) Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Je crée notre espace', style: text.titleMedium),
              const SizedBox(height: 4),
              const Text(
                'À faire par une seule personne : crée le projet Firebase en suivant le guide, '
                'puis importe ici le fichier google-services.json téléchargé à la fin.',
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse(kGuideUrl), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Ouvrir le guide Firebase'),
                ),
              ),
              FilledButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.upload_file),
                label: const Text('Importer google-services.json'),
              ),
              TextButton(
                onPressed: () => setState(() => _showJson = !_showJson),
                child: const Text('ou coller le contenu du fichier'),
              ),
              if (_showJson) ...[
                TextField(
                  controller: _json,
                  minLines: 3,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '{ "project_info": … }'),
                ),
                const SizedBox(height: 8),
                FilledButton.tonal(onPressed: () => _create(_json.text), child: const Text('Créer notre espace')),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ScanPage extends StatefulWidget {
  const _ScanPage();

  @override
  State<_ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<_ScanPage> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner l\'invitation')),
      body: MobileScanner(
        onDetect: (BarcodeCapture capture) {
          if (_done) return;
          for (final b in capture.barcodes) {
            final v = b.rawValue;
            if (v != null && v.contains(Invite.prefix)) {
              _done = true;
              Navigator.of(context).pop(v);
              return;
            }
          }
        },
      ),
    );
  }
}

/// QR code et texte d'invitation, pour relier (ou re-relier) l'autre téléphone.
class InviteCard extends StatelessWidget {
  const InviteCard({super.key, required this.invite});

  final Invite invite;

  @override
  Widget build(BuildContext context) {
    final link = inviteLink(invite);
    final text = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: QrImageView(data: link, size: 240, backgroundColor: Colors.white),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        "Sur l'autre téléphone : ouvre Cocon et choisis « Scanner le QR code ». "
        "Sur iPhone, l'appareil photo suffit : il ouvre la version web de Cocon.",
        style: text.bodyMedium,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 8),
      Center(
        child: TextButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: link));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Invitation copiée : envoie-la à l\'autre (message, mail…)')),
            );
          },
          icon: const Icon(Icons.copy),
          label: const Text("Copier l'invitation"),
        ),
      ),
    ]);
  }
}

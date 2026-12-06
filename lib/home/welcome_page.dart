import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../apps/registry.dart';
import '../core/settings.dart';
import '../core/web_env.dart';
import '../couple/cloud.dart';
import '../couple/pairing.dart';
import 'profile_widgets.dart';

enum _Step { intro, install, join, names, details, modules, pair, invite }

/// Premier lancement : présentation, prénoms, dates, choix des modules, puis
/// liaison des deux téléphones (création de l'espace ou invitation).
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.settings, this.invite});

  final AppSettings settings;

  /// Invitation trouvée dans l'adresse (version web ouverte par le QR code).
  final String? invite;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  late _Step _step;
  late final ProfileDraft _draft = ProfileDraft.from(widget.settings);
  Set<String> _hidden = <String>{};
  bool _joining = false;
  String? _nameError;

  bool get _needsInstall => kIsWeb && !isInstalledWebApp();

  @override
  void initState() {
    super.initState();
    _joining = widget.invite != null;
    _step = _joining ? (_needsInstall ? _Step.install : _Step.join) : _Step.intro;
  }

  void _go(_Step s) => setState(() => _step = s);

  void _start(bool joining) {
    _joining = joining;
    if (_needsInstall) {
      _go(_Step.install);
    } else {
      _afterInstall();
    }
  }

  void _afterInstall() => _go(_joining ? _Step.join : _Step.names);

  void _toModules() {
    _hidden = defaultHiddenTiles(widget.settings.babyMode);
    _go(_Step.modules);
  }

  Future<void> _finish() => widget.settings.finishSetup();

  @override
  Widget build(BuildContext context) {
    final bool canBack = _step != _Step.intro && _step != _Step.invite && !(_step == _Step.join && widget.invite != null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && canBack) _back();
      },
      child: Scaffold(
        appBar: _step == _Step.intro
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                leading: canBack ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: _back) : null,
                title: Text(_title),
              ),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 32), children: _content(context)),
        ),
      ),
    );
  }

  void _back() {
    switch (_step) {
      case _Step.install:
      case _Step.join when widget.invite == null:
      case _Step.names:
        _go(_Step.intro);
      case _Step.details:
        _go(_Step.names);
      case _Step.modules:
        _go(_joining ? _Step.join : _Step.details);
      case _Step.pair:
        _go(_Step.modules);
      default:
        break;
    }
  }

  String get _title => switch (_step) {
        _Step.intro => 'Cocon',
        _Step.install => 'Installer Cocon',
        _Step.join => 'Rejoindre notre espace',
        _Step.names => 'Vos prénoms',
        _Step.details => 'Votre histoire',
        _Step.modules => 'Modules',
        _Step.pair => 'Relier nos téléphones',
        _Step.invite => 'Inviter l\'autre',
      };

  List<Widget> _content(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    Widget next(String label, VoidCallback? onPressed) => Padding(
          padding: const EdgeInsets.only(top: 24),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: onPressed,
            child: Text(label),
          ),
        );

    switch (_step) {
      case _Step.intro:
        return <Widget>[
          const SizedBox(height: 48),
          Icon(Icons.favorite, size: 72, color: scheme.primary),
          const SizedBox(height: 16),
          Text('Cocon', style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(
            'Des petits jeux, des outils et un espace partagé rien qu\'à vous deux : messages, notes, agenda de bébé, mot du jour…',
            style: text.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Vos données restent dans votre propre projet Firebase, sur votre compte Google.',
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          next('Je commence', () => _start(false)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () => _start(true),
            icon: const Icon(Icons.qr_code_2),
            label: const Text("J'ai reçu une invitation"),
          ),
        ];

      case _Step.install:
        final bool apple = isAppleDevice();
        return <Widget>[
          Text(
            'Pour retrouver Cocon comme une vraie appli, ajoute-le d\'abord à l\'écran d\'accueil, puis ouvre-le depuis sa nouvelle icône.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                apple
                    ? '1. Dans Safari, touche le bouton Partager (le carré avec une flèche vers le haut).\n'
                        '2. Choisis « Sur l\'écran d\'accueil », puis « Ajouter ».\n'
                        '3. Ferme Safari et ouvre Cocon depuis l\'écran d\'accueil.'
                    : '1. Dans Chrome, touche le menu ⋮ en haut à droite.\n'
                        '2. Choisis « Installer l\'appli » ou « Ajouter à l\'écran d\'accueil ».\n'
                        '3. Ouvre Cocon depuis l\'écran d\'accueil.',
                style: text.bodyMedium,
              ),
            ),
          ),
          if (widget.invite != null) ...<Widget>[
            const SizedBox(height: 16),
            Text(
              'L\'appli installée ne verra pas cette invitation : copie-la maintenant, tu la colleras à l\'ouverture.',
              style: text.bodyMedium,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: widget.invite!));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invitation copiée')));
              },
              icon: const Icon(Icons.copy),
              label: const Text("Copier l'invitation"),
            ),
          ],
          const SizedBox(height: 24),
          TextButton(onPressed: _afterInstall, child: const Text('Continuer dans le navigateur')),
        ];

      case _Step.join:
        return <Widget>[
          PairingPanel(
            settings: widget.settings,
            initialInvite: widget.invite,
            showCreate: false,
            onDone: _toModules,
          ),
        ];

      case _Step.names:
        return <Widget>[
          Text('Les prénoms s\'affichent à l\'accueil, dans les jeux et les messages.', style: text.bodyLarge),
          const SizedBox(height: 20),
          ProfileForm(draft: _draft, showDates: false),
          if (_nameError != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_nameError!, style: TextStyle(color: scheme.error)),
          ),
          next('Suivant', () {
            if (_draft.nameA.trim().isEmpty || _draft.nameB.trim().isEmpty) {
              setState(() => _nameError = 'Indique les deux prénoms');
              return;
            }
            setState(() => _nameError = null);
            _go(_Step.details);
          }),
        ];

      case _Step.details:
        return <Widget>[
          Text('Tout est facultatif et modifiable plus tard dans les Réglages.', style: text.bodyLarge),
          const SizedBox(height: 12),
          ProfileForm(draft: _draft, showNames: false),
          next('Suivant', () async {
            await _draft.save(widget.settings);
            _toModules();
          }),
        ];

      case _Step.modules:
        return <Widget>[
          Text(
            'Choisis ce qui apparaît à l\'accueil. Tu pourras changer d\'avis dans les Réglages (ou par un appui long sur une tuile).',
            style: text.bodyLarge,
          ),
          ModulesList(
            isHidden: _hidden.contains,
            onToggle: (String id, bool visible) => setState(() => visible ? _hidden.remove(id) : _hidden.add(id)),
          ),
          next('Suivant', () async {
            await widget.settings.setHiddenTiles(_hidden);
            if (_joining) {
              await _finish();
            } else {
              _go(_Step.pair);
            }
          }),
        ];

      case _Step.pair:
        return <Widget>[
          Text(
            'Pour les applis partagées (messages, notes, agenda de bébé, jeux à distance), vos deux téléphones doivent être reliés par votre propre projet Firebase.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: 12),
          PairingPanel(settings: widget.settings, showJoin: false, onDone: () => _go(_Step.invite)),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _finish,
            child: const Text('Plus tard (les jeux et outils marchent sans)'),
          ),
        ];

      case _Step.invite:
        return <Widget>[
          Text('Notre espace est créé ! Il reste à y inviter ${Person.b.label}.', style: text.bodyLarge),
          const SizedBox(height: 16),
          FutureBuilder<CoupleCloud?>(
            future: CoupleCloud.instance(),
            builder: (BuildContext context, AsyncSnapshot<CoupleCloud?> snap) {
              final CoupleCloud? cloud = snap.data;
              if (cloud == null || !cloud.paired) return const Center(child: CircularProgressIndicator());
              return InviteCard(invite: cloud.invite(Person.a));
            },
          ),
          Text(
            'Tu retrouveras ce QR code dans Réglages → Notre espace.',
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          next('Terminer', _finish),
        ];
    }
  }
}

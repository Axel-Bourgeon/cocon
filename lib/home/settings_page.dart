import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:url_launcher/url_launcher.dart';

import '../core/settings.dart';
import '../couple/cloud.dart';
import '../couple/firebase_setup.dart';
import '../couple/pairing.dart';
import 'profile_widgets.dart';

const String kAppVersion = '0.1.0';

class SettingsPage extends StatefulWidget {
  const SettingsPage(this.settings, {super.key});

  final AppSettings settings;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _discordController;

  @override
  void initState() {
    super.initState();
    _discordController =
        TextEditingController(text: widget.settings.discordServerId);
  }

  @override
  void dispose() {
    _discordController.dispose();
    super.dispose();
  }

  Widget _sectionTitle(BuildContext context, String text) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 28, 0, 12),
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = widget.settings;
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (BuildContext context, Widget? child) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: <Widget>[
                _sectionTitle(context, 'Nous'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.favorite_border),
                  title: Text(settings.coupleTitle),
                  subtitle: Text(<String>[
                    if (settings.togetherSince != null) 'Ensemble depuis le ${dayLabel(settings.togetherSince!)}',
                  ].join('\n').ifEmpty('Prénoms, date de rencontre')),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(builder: (_) => _ProfilePage(settings)),
                  ),
                ),
                _sectionTitle(context, 'Bébé'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.child_friendly_outlined),
                  title: const Text("Bandeau bébé sur l'accueil"),
                  subtitle: const Text('Grossesse restante, ou âge du bébé'),
                  value: !settings.isHidden(kBabyBannerId),
                  onChanged: (bool v) => v ? settings.showTile(kBabyBannerId) : settings.hideTile(kBabyBannerId),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cake_outlined),
                  title: Text(babySummary(settings)),
                  subtitle: const Text('Pas encore né, ou déjà né (prénom, date de naissance)'),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => openBabyProfile(context, settings),
                ),
                _sectionTitle(context, 'Ce téléphone est celui de'),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<Person>(
                    showSelectedIcon: false,
                    emptySelectionAllowed: true,
                    segments: <ButtonSegment<Person>>[
                      for (final Person p in Person.values)
                        ButtonSegment<Person>(value: p, label: Text(p.label)),
                    ],
                    selected: <Person>{if (settings.me != null) settings.me!},
                    onSelectionChanged: (Set<Person> selection) {
                      if (selection.isNotEmpty) settings.setMe(selection.first);
                    },
                  ),
                ),
                _sectionTitle(context, 'Notre espace'),
                _CoupleSpace(settings),
                _sectionTitle(context, 'Thème'),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<ThemeMode>>[
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text('Système'),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Clair'),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Sombre'),
                      ),
                    ],
                    selected: <ThemeMode>{settings.themeMode},
                    onSelectionChanged: (Set<ThemeMode> selection) {
                      if (selection.isNotEmpty) {
                        settings.setThemeMode(selection.first);
                      }
                    },
                  ),
                ),
                _sectionTitle(context, 'Couleur'),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: <Widget>[
                    for (final Color color in kSeedChoices)
                      _ColorDot(
                        color: color,
                        selected: color.toARGB32() == settings.seedColor,
                        onTap: () => settings.setSeedColor(color.toARGB32()),
                      ),
                  ],
                ),
                _sectionTitle(context, 'Modules'),
                Text(
                  'Tuiles affichées à l\'accueil.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                ModulesList(
                  showBabyBanner: false,
                  isHidden: settings.isHidden,
                  onToggle: (String id, bool visible) => visible ? settings.showTile(id) : settings.hideTile(id),
                ),
                if (!settings.isHidden('discord')) ...<Widget>[
                _sectionTitle(context, 'Discord'),
                TextField(
                  controller: _discordController,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Identifiant du serveur (facultatif)',
                    border: OutlineInputBorder(),
                    helperMaxLines: 4,
                    helperText: 'Discord → Paramètres → Avancés → Mode '
                        'développeur, puis appui long sur le serveur → '
                        "Copier l'identifiant",
                  ),
                  onChanged: (String value) {
                    settings.setDiscordServerId(value);
                  },
                ),
                ],
                if (!settings.isHidden('agenda')) ...<Widget>[
                _sectionTitle(context, 'Agenda'),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<CalendarApp>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<CalendarApp>>[
                      for (final CalendarApp c in CalendarApp.values)
                        ButtonSegment<CalendarApp>(
                          value: c,
                          label: Text(c.label),
                        ),
                    ],
                    selected: <CalendarApp>{settings.calendarApp},
                    onSelectionChanged: (Set<CalendarApp> selection) {
                      if (selection.isNotEmpty) {
                        settings.setCalendarApp(selection.first);
                      }
                    },
                  ),
                ),
                ],
                _sectionTitle(context, 'À propos'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Cocon'),
                  subtitle: const Text('Version $kAppVersion'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.menu_book_outlined),
                  title: const Text('Guide de configuration Firebase'),
                  onTap: () => launchUrl(Uri.parse(kGuideUrl), mode: LaunchMode.externalApplication),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// Modification des prénoms et dates (partagés avec l'autre téléphone).
class _ProfilePage extends StatefulWidget {
  const _ProfilePage(this.settings);

  final AppSettings settings;

  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  late final ProfileDraft _draft = ProfileDraft.from(widget.settings);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nous')),
      body: ListView(padding: const EdgeInsets.all(24), children: <Widget>[
        ProfileForm(draft: _draft, me: widget.settings.me, showBaby: false),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () async {
            await _draft.save(widget.settings);
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Enregistrer'),
        ),
      ]),
    );
  }
}

/// Résumé du bébé pour les réglages.
String babySummary(AppSettings s) {
  final String who = s.babyName.isEmpty ? 'Bébé' : s.babyName;
  switch (s.babyMode) {
    case BabyMode.expected:
      return s.lastPeriod == null ? 'Pas encore né (date à indiquer)' : 'Pas encore né';
    case BabyMode.born:
      return s.birthDate == null ? '$who : date de naissance à indiquer' : '$who, né·e le ${dayLabel(s.birthDate!)}';
    case BabyMode.none:
      return 'À renseigner';
  }
}

/// Ouvre la fiche du bébé.
Future<void> openBabyProfile(BuildContext context, AppSettings settings) =>
    Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => _BabyProfilePage(settings)));

/// Bébé pas encore né (décompte de grossesse) ou déjà né (prénom, date de
/// naissance, âge). Partagé avec l'autre téléphone.
class _BabyProfilePage extends StatefulWidget {
  const _BabyProfilePage(this.settings);

  final AppSettings settings;

  @override
  State<_BabyProfilePage> createState() => _BabyProfilePageState();
}

class _BabyProfilePageState extends State<_BabyProfilePage> {
  late final ProfileDraft _draft = ProfileDraft.from(widget.settings);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bébé')),
      body: ListView(padding: const EdgeInsets.all(24), children: <Widget>[
        ProfileForm(
          draft: _draft,
          me: widget.settings.me,
          showNames: false,
          showDates: false,
          babyChoices: const <BabyMode>[BabyMode.expected, BabyMode.born],
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () async {
            await _draft.save(widget.settings);
            // Renseigner le bébé, c'est vouloir voir le bandeau.
            if (_draft.babyMode != BabyMode.none) await widget.settings.showTile(kBabyBannerId);
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Enregistrer'),
        ),
      ]),
    );
  }
}

/// État de la liaison des téléphones : relier, montrer l'invitation, ou
/// changer de projet Firebase.
class _CoupleSpace extends StatefulWidget {
  const _CoupleSpace(this.settings);

  final AppSettings settings;

  @override
  State<_CoupleSpace> createState() => _CoupleSpaceState();
}

class _CoupleSpaceState extends State<_CoupleSpace> {
  late Future<CoupleCloud?> _cloud = _load();

  Future<CoupleCloud?> _load() async {
    if (!CoupleCloud.configured) return null;
    try {
      return await CoupleCloud.instance();
    } catch (_) {
      return null;
    }
  }

  void _refresh() => setState(() => _cloud = _load());

  Future<void> _pair() async {
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Relier nos téléphones')),
        body: ListView(padding: const EdgeInsets.all(20), children: <Widget>[
          PairingPanel(settings: widget.settings, onDone: () => Navigator.of(context).pop()),
        ]),
      ),
    ));
    _refresh();
  }

  Future<void> _reset() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Délier ce téléphone ?'),
        content: const Text(
          'Ce téléphone oublie notre espace et le projet Firebase. Les données restent dans Firebase : '
          'il suffira de rescanner l\'invitation de l\'autre pour les retrouver. Ferme ensuite complètement l\'appli.',
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Délier')),
        ],
      ),
    );
    if (ok != true) return;
    final CoupleCloud? cloud = await _cloud;
    await cloud?.leave();
    await FirebaseSetup.clear();
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return FutureBuilder<CoupleCloud?>(
      future: _cloud,
      builder: (BuildContext context, AsyncSnapshot<CoupleCloud?> snap) {
        if (snap.connectionState == ConnectionState.waiting) return const LinearProgressIndicator();
        final CoupleCloud? cloud = snap.data;
        final Person? me = widget.settings.me;
        if (cloud == null || !cloud.paired || me == null) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
            Text(
              'Pas encore relié : les messages, notes et jeux à distance ont besoin de votre projet Firebase.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(onPressed: _pair, icon: const Icon(Icons.link), label: const Text('Relier nos téléphones')),
          ]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cloud_done_outlined),
            title: Text('Projet ${FirebaseSetup.options?.projectId ?? ''}'),
            subtitle: Text('Relié en tant que ${me.label}'),
          ),
          FilledButton.tonalIcon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (BuildContext context) => AlertDialog(
                title: const Text('Invitation'),
                content: SingleChildScrollView(child: InviteCard(invite: cloud.invite(me))),
                actions: <Widget>[TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
              ),
            ),
            icon: const Icon(Icons.qr_code_2),
            label: const Text("Afficher l'invitation (QR code)"),
          ),
          TextButton(onPressed: _reset, child: const Text('Délier ce téléphone')),
        ]);
      },
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Couleur',
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: selected ? scheme.onSurface : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: selected
              ? const Icon(Icons.check, color: Colors.white, size: 22)
              : null,
        ),
      ),
    );
  }
}

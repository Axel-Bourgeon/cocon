import 'package:flutter/material.dart';

import '../apps/registry.dart';
import '../core/settings.dart';

/// Brouillon des infos partagées du couple (prénoms, dates, bébé), modifié
/// par [ProfileForm] puis enregistré d'un coup.
class ProfileDraft {
  ProfileDraft.from(AppSettings s)
      : nameA = s.nameA,
        nameB = s.nameB,
        since = s.togetherSince,
        babyMode = s.babyMode,
        lastPeriod = s.lastPeriod,
        birth = s.birthDate,
        babyName = s.babyName;

  String nameA;
  String nameB;
  DateTime? since;
  BabyMode babyMode;
  DateTime? lastPeriod;
  DateTime? birth;
  String babyName;

  Future<void> save(AppSettings s) => s.setProfile(<String, Object?>{
        'nameA': nameA,
        'nameB': nameB,
        'since': isoDay(since),
        'babyMode': babyMode.name,
        'lastPeriod': isoDay(lastPeriod),
        'birth': isoDay(birth),
        'babyName': babyName,
      });
}

String dayLabel(DateTime d) {
  const List<String> months = <String>[
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin', //
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];
  return '${d.day == 1 ? '1er' : d.day} ${months[d.month - 1]} ${d.year}';
}

/// Formulaire des infos partagées. [me] : la personne de ce téléphone (pour
/// écrire « Ton prénom »), null si pas encore connue (= personne A).
class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.draft,
    this.me,
    this.showNames = true,
    this.showDates = true,
    this.showBaby = true,
    this.babyChoices = BabyMode.values,
  });

  final ProfileDraft draft;
  final Person? me;
  final bool showNames;
  final bool showDates;
  final bool showBaby;

  /// Choix proposés pour le bébé (sans « Aucun » dans les réglages).
  final List<BabyMode> babyChoices;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final TextEditingController _a = TextEditingController(text: widget.draft.nameA);
  late final TextEditingController _b = TextEditingController(text: widget.draft.nameB);
  late final TextEditingController _baby = TextEditingController(text: widget.draft.babyName);

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    _baby.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime? initial, {required DateTime first, required DateTime last}) async {
    final DateTime now = DateTime.now();
    DateTime init = initial ?? DateTime(now.year, now.month, now.day);
    if (init.isBefore(first)) init = first;
    if (init.isAfter(last)) init = last;
    final DateTime? d = await showDatePicker(context: context, initialDate: init, firstDate: first, lastDate: last);
    return d == null ? null : DateTime.utc(d.year, d.month, d.day);
  }

  Widget _dateTile({
    required String title,
    required DateTime? value,
    required String empty,
    required ValueChanged<DateTime> onPicked,
    VoidCallback? onClear,
    required DateTime first,
    required DateTime last,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.event_outlined),
      title: Text(title),
      subtitle: Text(value == null ? empty : dayLabel(value)),
      trailing: value != null && onClear != null
          ? IconButton(tooltip: 'Effacer', icon: const Icon(Icons.close), onPressed: onClear)
          : null,
      onTap: () async {
        final DateTime? d = await _pick(value, first: first, last: last);
        if (d != null) setState(() => onPicked(d));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ProfileDraft d = widget.draft;
    final bool meIsB = widget.me == Person.b;
    final DateTime now = DateTime.now();
    final TextTheme text = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
      if (widget.showNames) ...<Widget>[
        TextField(
          controller: meIsB ? _b : _a,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Ton prénom'),
          onChanged: (String v) => meIsB ? d.nameB = v : d.nameA = v,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: meIsB ? _a : _b,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Prénom de ton ou ta partenaire'),
          onChanged: (String v) => meIsB ? d.nameA = v : d.nameB = v,
        ),
      ],
      if (widget.showDates) ...<Widget>[
        if (widget.showNames) const SizedBox(height: 12),
        _dateTile(
          title: 'Ensemble depuis',
          value: d.since,
          empty: 'Facultatif : affiche un compteur à l\'accueil',
          onPicked: (DateTime v) => d.since = v,
          onClear: () => setState(() => d.since = null),
          first: DateTime(1950),
          last: now,
        ),
      ],
      if (widget.showBaby) ...<Widget>[
        if (widget.showDates) ...<Widget>[
          const SizedBox(height: 8),
          Text('Bébé', style: text.titleSmall),
        ],
        const SizedBox(height: 8),
        SegmentedButton<BabyMode>(
          showSelectedIcon: false,
          emptySelectionAllowed: true,
          segments: <ButtonSegment<BabyMode>>[
            for (final BabyMode m in widget.babyChoices)
              ButtonSegment<BabyMode>(
                value: m,
                label: Text(widget.babyChoices.length < 3 ? m.longLabel : m.label, textAlign: TextAlign.center),
              ),
          ],
          selected: <BabyMode>{if (widget.babyChoices.contains(d.babyMode)) d.babyMode},
          onSelectionChanged: (Set<BabyMode> s) {
            if (s.isNotEmpty) setState(() => d.babyMode = s.first);
          },
        ),
        if (d.babyMode == BabyMode.expected)
          _dateTile(
            title: 'Premier jour des dernières règles',
            value: d.lastPeriod,
            empty: 'À indiquer pour le décompte et les semaines de grossesse',
            onPicked: (DateTime v) => d.lastPeriod = v,
            first: now.subtract(const Duration(days: 320)),
            last: now,
          ),
        if (d.babyMode == BabyMode.born) ...<Widget>[
          _dateTile(
            title: 'Date de naissance',
            value: d.birth,
            empty: 'À indiquer pour afficher son âge',
            onPicked: (DateTime v) => d.birth = v,
            first: DateTime(now.year - 18),
            last: now,
          ),
          TextField(
            controller: _baby,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Prénom du bébé'),
            onChanged: (String v) => d.babyName = v,
          ),
        ],
      ],
    ]);
  }
}

/// Liste des modules (tuiles) à afficher ou masquer, par catégorie.
class ModulesList extends StatelessWidget {
  const ModulesList({super.key, required this.isHidden, required this.onToggle, this.showBabyBanner = true});

  final bool Function(String id) isHidden;

  /// Interrupteur du bandeau bébé (il a sa propre section dans les réglages).
  final bool showBabyBanner;
  final void Function(String id, bool visible) onToggle;

  @override
  Widget build(BuildContext context) {
    final List<SubApp> apps = buildRegistry();
    final ThemeData theme = Theme.of(context);
    Widget sw(String id, IconData icon, String title, String subtitle) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          value: !isHidden(id),
          onChanged: (bool v) => onToggle(id, v),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
      for (final TileCategory c in TileCategory.values) ...<Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(c.label, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
        ),
        if (c == TileCategory.couple && showBabyBanner)
          sw(kBabyBannerId, Icons.child_friendly_outlined, 'Bandeau bébé (accueil)', 'Décompte ou âge du bébé'),
        for (final SubApp a in apps.where((SubApp a) => a.category == c))
          sw(a.id, a.icon, a.title, a.external ? '${a.subtitle} · ouvre une autre appli' : a.subtitle),
      ],
    ]);
  }
}

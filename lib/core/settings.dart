import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tuiles masquées tant que le couple ne les a pas activées : elles ouvrent
/// d'autres applis, que tout le monde n'utilise pas.
const List<String> kDefaultHiddenTiles = <String>['habitkit', 'discord', 'agenda', kBabyBannerId];

/// Bandeau bébé de l'accueil (masquable comme une tuile).
const String kBabyBannerId = 'bandeau_bebe';

/// Où en est le couple côté bébé (pour le bandeau de l'accueil).
enum BabyMode {
  none('Aucun'),
  expected('Attendu'),
  born('Né');

  const BabyMode(this.label);

  /// Libellé des réglages (deux choix seulement, plus de place).
  String get longLabel => switch (this) {
        BabyMode.none => 'Aucun',
        BabyMode.expected => 'Pas encore né',
        BabyMode.born => 'Déjà né',
      };
  final String label;
}

/// Appli d'agenda ouverte par la tuile « Agenda ».
enum CalendarApp {
  google('Google Agenda', 'com.google.android.calendar', null),
  outlook('Outlook', 'com.microsoft.office.outlook', 'ms-outlook://events');

  const CalendarApp(this.label, this.package, this.deepLink);

  final String label;
  final String package;

  /// Lien ouvrant directement la vue agenda (Outlook s'ouvre sinon sur les mails).
  final String? deepLink;
}

/// Les deux personnes du couple. « a » a créé l'espace partagé, « b » l'a
/// rejoint. Les prénoms viennent des réglages (partagés entre les téléphones).
enum Person {
  a,
  b;

  static final Map<Person, String> _names = <Person, String>{a: 'Personne 1', b: 'Personne 2'};

  static void setNames(String nameA, String nameB) {
    _names[a] = nameA.trim().isEmpty ? 'Personne 1' : nameA.trim();
    _names[b] = nameB.trim().isEmpty ? 'Personne 2' : nameB.trim();
  }

  String get label => _names[this]!;

  Person get other => this == a ? b : a;

  static Person? fromName(String? name) => values.where((Person p) => p.name == name).firstOrNull;
}

/// Couleur de base par défaut (vert sauge doux).
const int kDefaultSeedColor = 0xFF6B8E7F;

/// Couleurs proposées dans les Réglages (tons doux et sobres).
const List<Color> kSeedChoices = <Color>[
  Color(0xFF6B8E7F), // sauge
  Color(0xFF7C93B0), // bleu brume
  Color(0xFF8E7CB3), // lavande
  Color(0xFFB07C8E), // vieux rose
  Color(0xFFC49A6C), // sable
  Color(0xFFB5715D), // terre cuite
  Color(0xFF5E9CA0), // lagon
  Color(0xFF7A7F87), // ardoise
];

const String _kSeedColorKey = 'settings.seedColor';
const String _kThemeModeKey = 'settings.themeMode';
const String _kDiscordKey = 'settings.discordServerId';
const String _kHiddenTilesKey = 'settings.hiddenTiles';
const String _kCalendarKey = 'settings.calendarApp';
const String _kMeKey = 'settings.me';
const String _kFavoritesKey = 'settings.favorites';
const String _kNameAKey = 'settings.nameA';
const String _kNameBKey = 'settings.nameB';
const String _kSinceKey = 'settings.since';
const String _kBabyModeKey = 'settings.babyMode';
const String _kLastPeriodKey = 'settings.lastPeriod';
const String _kBirthKey = 'settings.birth';
const String _kBabyNameKey = 'settings.babyName';
const String _kSetupDoneKey = 'setup.done';

DateTime? _date(String? s) {
  final DateTime? d = s == null || s.isEmpty ? null : DateTime.tryParse(s);
  return d == null ? null : DateTime.utc(d.year, d.month, d.day);
}

/// « 2026-12-06 » (format des dates partagées).
String? isoDay(DateTime? d) =>
    d == null ? null : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class AppSettings extends ChangeNotifier {
  AppSettings._(
    this._prefs, {
    required int seedColor,
    required ThemeMode themeMode,
    required String discordServerId,
    required List<String> hiddenTiles,
    required List<String> favorites,
    required CalendarApp calendarApp,
    required Person? me,
  })  : _seedColor = seedColor,
        _themeMode = themeMode,
        _discordServerId = discordServerId,
        _hiddenTiles = hiddenTiles,
        _favorites = favorites,
        _calendarApp = calendarApp,
        _me = me {
    _readProfile();
  }

  final SharedPreferences _prefs;

  String _nameA = '';
  String _nameB = '';
  DateTime? _since;
  BabyMode _babyMode = BabyMode.none;
  DateTime? _lastPeriod;
  DateTime? _birth;
  String _babyName = '';

  /// Appelé quand l'utilisateur modifie une info partagée (prénoms, dates) :
  /// l'espace du couple la recopie pour l'autre téléphone.
  void Function(Map<String, Object?> profile)? onProfileEdited;

  void _readProfile() {
    _nameA = _prefs.getString(_kNameAKey) ?? '';
    _nameB = _prefs.getString(_kNameBKey) ?? '';
    _since = _date(_prefs.getString(_kSinceKey));
    _babyMode = BabyMode.values.firstWhere(
      (BabyMode m) => m.name == _prefs.getString(_kBabyModeKey),
      orElse: () => BabyMode.none,
    );
    _lastPeriod = _date(_prefs.getString(_kLastPeriodKey));
    _birth = _date(_prefs.getString(_kBirthKey));
    _babyName = _prefs.getString(_kBabyNameKey) ?? '';
    Person.setNames(_nameA, _nameB);
  }

  int _seedColor;
  ThemeMode _themeMode;
  String _discordServerId;
  List<String> _hiddenTiles;
  List<String> _favorites;
  CalendarApp _calendarApp;
  Person? _me;

  /// Charge les réglages depuis le stockage local.
  static Future<AppSettings> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return AppSettings._(
      prefs,
      seedColor: prefs.getInt(_kSeedColorKey) ?? kDefaultSeedColor,
      themeMode: _themeModeFromString(prefs.getString(_kThemeModeKey)),
      discordServerId: prefs.getString(_kDiscordKey) ?? '',
      hiddenTiles: List<String>.of(
        prefs.getStringList(_kHiddenTilesKey) ?? kDefaultHiddenTiles,
      ),
      favorites: List<String>.of(
        prefs.getStringList(_kFavoritesKey) ?? const <String>[],
      ),
      calendarApp: CalendarApp.values.firstWhere(
        (CalendarApp c) => c.name == prefs.getString(_kCalendarKey),
        orElse: () => CalendarApp.google,
      ),
      me: Person.fromName(prefs.getString(_kMeKey)),
    );
  }

  /// Relit les réglages (après une restauration depuis la sauvegarde).
  Future<void> reload() async {
    await _prefs.reload();
    final AppSettings fresh = await load();
    _seedColor = fresh._seedColor;
    _themeMode = fresh._themeMode;
    _discordServerId = fresh._discordServerId;
    _hiddenTiles = fresh._hiddenTiles;
    _favorites = fresh._favorites;
    _calendarApp = fresh._calendarApp;
    _me = fresh._me;
    _readProfile();
    notifyListeners();
  }

  // ---- Infos partagées du couple ----

  String get nameA => _nameA;
  String get nameB => _nameB;

  /// « Léa & Hugo », ou le nom de l'appli tant que les prénoms sont vides.
  String get coupleTitle =>
      _nameA.isEmpty && _nameB.isEmpty ? 'Cocon' : '${Person.a.label} & ${Person.b.label}';

  DateTime? get togetherSince => _since;
  BabyMode get babyMode => _babyMode;
  DateTime? get lastPeriod => _lastPeriod;
  DateTime? get birthDate => _birth;
  String get babyName => _babyName;

  /// Infos partagées, au format de Firestore (couples/{code}.profile).
  Map<String, Object?> get profile => <String, Object?>{
        'nameA': _nameA,
        'nameB': _nameB,
        'since': isoDay(_since),
        'babyMode': _babyMode.name,
        'lastPeriod': isoDay(_lastPeriod),
        'birth': isoDay(_birth),
        'babyName': _babyName,
      };

  Future<void> _writeString(String key, String? value) =>
      value == null || value.isEmpty ? _prefs.remove(key) : _prefs.setString(key, value);

  /// Enregistre les infos partagées. [edited] : modifiées ici par
  /// l'utilisateur (et non reçues de l'autre téléphone).
  Future<void> setProfile(Map<String, Object?> p, {bool edited = true}) async {
    String? s(String k) => p[k] is String ? p[k] as String : null;
    final Map<String, Object?> before = profile;
    await _writeString(_kNameAKey, s('nameA')?.trim());
    await _writeString(_kNameBKey, s('nameB')?.trim());
    await _writeString(_kSinceKey, s('since'));
    await _writeString(_kBabyModeKey, s('babyMode'));
    await _writeString(_kLastPeriodKey, s('lastPeriod'));
    await _writeString(_kBirthKey, s('birth'));
    await _writeString(_kBabyNameKey, s('babyName')?.trim());
    _readProfile();
    final Map<String, Object?> after = profile;
    if (before.keys.every((String k) => before[k] == after[k])) return;
    notifyListeners();
    if (edited) onProfileEdited?.call(after);
  }

  Future<void> updateProfile({
    String? nameA,
    String? nameB,
    DateTime? since,
    bool clearSince = false,
    BabyMode? babyMode,
    DateTime? lastPeriod,
    DateTime? birth,
    String? babyName,
  }) {
    final Map<String, Object?> p = profile;
    if (nameA != null) p['nameA'] = nameA;
    if (nameB != null) p['nameB'] = nameB;
    if (since != null) p['since'] = isoDay(since);
    if (clearSince) p['since'] = null;
    if (babyMode != null) p['babyMode'] = babyMode.name;
    if (lastPeriod != null) p['lastPeriod'] = isoDay(lastPeriod);
    if (birth != null) p['birth'] = isoDay(birth);
    if (babyName != null) p['babyName'] = babyName;
    return setProfile(p);
  }

  /// Le premier lancement (accueil, prénoms, modules) est terminé.
  bool get setupDone => _prefs.getBool(_kSetupDoneKey) ?? false;

  Future<void> finishSetup() async {
    await _prefs.setBool(_kSetupDoneKey, true);
    notifyListeners();
  }

  Future<void> setHiddenTiles(Iterable<String> ids) async {
    _hiddenTiles = ids.toSet().toList();
    notifyListeners();
    await _prefs.setStringList(_kHiddenTilesKey, _hiddenTiles);
  }

  static ThemeMode _themeModeFromString(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  int get seedColor => _seedColor;
  ThemeMode get themeMode => _themeMode;
  String get discordServerId => _discordServerId;
  List<String> get hiddenTiles => List<String>.unmodifiable(_hiddenTiles);

  CalendarApp get calendarApp => _calendarApp;

  /// null tant que la personne n'a pas choisi dans les Réglages.
  Person? get me => _me;

  Future<void> setMe(Person value) async {
    if (value == _me) return;
    _me = value;
    notifyListeners();
    await _prefs.setString(_kMeKey, value.name);
  }

  bool isHidden(String id) => _hiddenTiles.contains(id);

  /// Applis favorites, dans l'ordre où elles ont été ajoutées.
  List<String> get favorites => List<String>.unmodifiable(_favorites);
  bool isFavorite(String id) => _favorites.contains(id);

  Future<void> toggleFavorite(String id) async {
    _favorites = _favorites.contains(id)
        ? _favorites.where((String e) => e != id).toList()
        : <String>[..._favorites, id];
    notifyListeners();
    await _prefs.setStringList(_kFavoritesKey, _favorites);
  }

  Future<void> setCalendarApp(CalendarApp value) async {
    if (value == _calendarApp) return;
    _calendarApp = value;
    notifyListeners();
    await _prefs.setString(_kCalendarKey, value.name);
  }

  Future<void> setSeedColor(int value) async {
    if (value == _seedColor) return;
    _seedColor = value;
    notifyListeners();
    await _prefs.setInt(_kSeedColorKey, value);
  }

  Future<void> setThemeMode(ThemeMode value) async {
    if (value == _themeMode) return;
    _themeMode = value;
    notifyListeners();
    await _prefs.setString(_kThemeModeKey, _themeModeToString(value));
  }

  Future<void> setDiscordServerId(String value) async {
    final String trimmed = value.trim();
    if (trimmed == _discordServerId) return;
    _discordServerId = trimmed;
    notifyListeners();
    await _prefs.setString(_kDiscordKey, trimmed);
  }

  Future<void> hideTile(String id) async {
    if (_hiddenTiles.contains(id)) return;
    _hiddenTiles = <String>[..._hiddenTiles, id];
    notifyListeners();
    await _prefs.setStringList(_kHiddenTilesKey, _hiddenTiles);
  }

  Future<void> showTile(String id) async {
    if (!_hiddenTiles.contains(id)) return;
    _hiddenTiles = _hiddenTiles.where((String e) => e != id).toList();
    notifyListeners();
    await _prefs.setStringList(_kHiddenTilesKey, _hiddenTiles);
  }
}

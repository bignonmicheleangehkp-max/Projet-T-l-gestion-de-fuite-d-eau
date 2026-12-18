class EspDevice {
  EspDevice({
    String? id,
    required this.name,
    required this.site,
    this.token = '',
    this.intervalSec = 10.0,
    this.baseFlow = 4.2,
    this.basePressure = 3.1,
    this.hasPressure = true,
    this.randomMode = false,
    this.leakProbPct = 1.2,
    this.outageProbPct = 0.8,
    this.useBadToken = false,
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();

  final String id;
  String name;

  /// Champ "site" du JSON (SITE_NAME dans le sketch).
  String site;

  /// Token de la carte (API_TOKEN), envoyé dans l'en-tête HTTP.
  String token;

  /// Secondes entre deux mesures (measureDelay = 10000 ms dans le sketch).
  double intervalSec;

  /// Débit (L/min) et pression (bar) nominaux EN AMONT (capteur 2).
  double baseFlow;
  double basePressure;

  /// false => pressions envoyées à null (USE_PRESSURE_SENSORS = false).
  bool hasPressure;

  /// Mode aléatoire : fuites et coupures au hasard.
  bool randomMode;

  /// Probabilités par mesure, en %.
  double leakProbPct;
  double outageProbPct;

  /// true => envoie un faux token pour tester le rejet côté serveur.
  bool useBadToken;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'site': site,
        'token': token,
        'intervalSec': intervalSec,
        'baseFlow': baseFlow,
        'basePressure': basePressure,
        'hasPressure': hasPressure,
        'randomMode': randomMode,
        'leakProbPct': leakProbPct,
        'outageProbPct': outageProbPct,
        'useBadToken': useBadToken,
      };

  factory EspDevice.fromJson(Map<String, dynamic> j) => EspDevice(
        id: j['id'] as String?,
        name: j['name'] as String? ?? 'ESP32',
        site: j['site'] as String? ?? 'Site_1',
        token: j['token'] as String? ?? '',
        intervalSec: (j['intervalSec'] as num?)?.toDouble() ?? 10.0,
        baseFlow: (j['baseFlow'] as num?)?.toDouble() ?? 4.2,
        basePressure: (j['basePressure'] as num?)?.toDouble() ?? 3.1,
        hasPressure: j['hasPressure'] as bool? ?? true,
        randomMode: j['randomMode'] as bool? ?? false,
        leakProbPct: (j['leakProbPct'] as num?)?.toDouble() ?? 1.2,
        outageProbPct: (j['outageProbPct'] as num?)?.toDouble() ?? 0.8,
        useBadToken: j['useBadToken'] as bool? ?? false,
      );
}

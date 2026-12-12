enum Scenario { normal, leak, stopped, noise }

extension ScenarioLabel on Scenario {
  String get label => switch (this) {
        Scenario.normal => 'Normal',
        Scenario.leak => 'Fuite (pression qui chute, débit élevé)',
        Scenario.stopped => 'Arrêt (débit nul)',
        Scenario.noise => 'Instable (valeurs bruitées)',
      };
}

class EspDevice {
  EspDevice({
    String? id,
    required this.name,
    required this.site,
    this.token = '',
    this.intervalSec = 10,
    this.baseFlow1 = 12,
    this.baseFlow2 = 8,
    this.basePressure1 = 3.5,
    this.basePressure2 = 3.2,
    this.hasPressure = true,
    this.scenario = Scenario.normal,
    this.useBadToken = false,
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();

  final String id;
  String name;
  String site;

  /// Token propre a cet ESP32, envoye dans l'en-tete HTTP.
  String token;
  int intervalSec;
  double baseFlow1;
  double baseFlow2;
  double basePressure1;
  double basePressure2;

  /// false => pression envoyee a null (comme USE_PRESSURE_SENSORS = false).
  bool hasPressure;
  Scenario scenario;

  /// true => envoie un faux token pour tester le rejet cote serveur.
  bool useBadToken;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'site': site,
        'token': token,
        'intervalSec': intervalSec,
        'baseFlow1': baseFlow1,
        'baseFlow2': baseFlow2,
        'basePressure1': basePressure1,
        'basePressure2': basePressure2,
        'hasPressure': hasPressure,
        'scenario': scenario.name,
        'useBadToken': useBadToken,
      };

  factory EspDevice.fromJson(Map<String, dynamic> j) => EspDevice(
        id: j['id'] as String?,
        name: j['name'] as String? ?? 'ESP32',
        site: j['site'] as String? ?? 'Site_1',
        token: j['token'] as String? ?? '',
        intervalSec: (j['intervalSec'] as num?)?.toInt() ?? 10,
        baseFlow1: (j['baseFlow1'] as num?)?.toDouble() ?? 12,
        baseFlow2: (j['baseFlow2'] as num?)?.toDouble() ?? 8,
        basePressure1: (j['basePressure1'] as num?)?.toDouble() ?? 3.5,
        basePressure2: (j['basePressure2'] as num?)?.toDouble() ?? 3.2,
        hasPressure: j['hasPressure'] as bool? ?? true,
        scenario: Scenario.values.firstWhere(
          (s) => s.name == j['scenario'],
          orElse: () => Scenario.normal,
        ),
        useBadToken: j['useBadToken'] as bool? ?? false,
      );
}

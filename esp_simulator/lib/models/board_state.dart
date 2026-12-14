import '../services/server_rules.dart';
import 'measurement.dart';

/// Situation simulée sur la carte.
enum Situation {
  normal,
  light, // fuite légère  => ALERTE
  major, // fuite majeure => CRITIQUE (si les pressions sont présentes)
  pressureOnly, // chute de pression seule => aucune alerte
  flow1Null, // débit 1 absent => mesure ignorée
  flow2Null, // débit 2 absent => mesure ignorée
  cycle, // création -> escalade -> résolution, en boucle
  manual, // valeurs saisies
}

/// État d'exécution d'une carte.
class BoardState {
  Situation situation = Situation.normal;
  int? leakLeft; // null = jusqu'à réparation manuelle
  bool outage = false; // WiFi perdu : envois annulés
  int? outageLeft; // null = jusqu'à reprise manuelle
  bool sensorFault = false; // capteurs de pression HS (valeurs null)
  int t = 0;
  int cycleStep = 0;

  // Valeurs de la situation « manuel » (null = capteur absent).
  double? manualFlow1 = 4.2;
  double? manualFlow2 = 4.2;
  double? manualPressure1 = 3.1;
  double? manualPressure2 = 3.1;

  Measurement? last;
  double ecart = 0; // (flow2 - flow1) / flow2, en %

  // Comme le firmware : lastHttpCode (0 = rien envoyé, -1 = pas de réseau).
  int lastHttpCode = 0;
  String? lastError;
  DateTime? lastSentAt;
  String lastTag = '';
  int sent = 0; // envois réussis (2xx)
  int failed = 0; // envois refusés ou en échec
  int cancelled = 0; // envois annulés (WiFi coupé)

  /// `leak` du firmware : flow_rate1 < flow_rate2 - FLOW_TOLERANCE.
  bool leakFlag = false;

  /// LED verte du firmware : !leak && lastHttpCode == 201.
  bool get ledGreen => !leakFlag && lastHttpCode == 201;

  // Alertes attendues côté serveur (simulées avec les mêmes règles).
  Severity? openAlert;
  ExpectedResult? lastExpected;
  int created = 0;
  int escalated = 0;
  int resolved = 0;

  String get etatLabel {
    final base = switch (situation) {
      Situation.normal => 'normal',
      Situation.light => 'FUITE LÉGÈRE',
      Situation.major => 'FUITE MAJEURE',
      Situation.pressureOnly => 'CHUTE DE PRESSION SEULE',
      Situation.flow1Null => 'DÉBIT 1 ABSENT',
      Situation.flow2Null => 'DÉBIT 2 ABSENT',
      Situation.cycle => 'CYCLE COMPLET',
      Situation.manual => 'VALEURS MANUELLES',
    };
    return sensorFault ? '$base + pressions HS' : base;
  }
}

class AppSettings {
  AppSettings({
    this.baseUrl = 'http://localhost:8081/api/measurements/',
    this.tokenHeader = 'Authorization',
    this.tokenPrefix = 'Token ',
    this.timeoutSec = 5,
    this.seed,
    this.flowTolerance = 0.5,
    this.pressureTolerance = 0.1,
  });

  /// URL complète de l'endpoint (serverName dans le sketch ESP32).
  String baseUrl;

  /// Nom de l'en-tête HTTP qui porte le token de la carte.
  String tokenHeader;

  /// Préfixe du token : le firmware envoie "Authorization: Token <API_TOKEN>".
  String tokenPrefix;
  int timeoutSec;

  /// Graine aléatoire ; null = différent à chaque fois.
  int? seed;

  /// Doivent correspondre à FLOW_TOLERANCE du firmware et à
  /// FLOW_TOLERANCE / PRESSURE_TOLERANCE du backend.
  double flowTolerance;
  double pressureTolerance;

  Map<String, dynamic> toJson() => {
        'baseUrl': baseUrl,
        'tokenHeader': tokenHeader,
        'tokenPrefix': tokenPrefix,
        'timeoutSec': timeoutSec,
        'seed': seed,
        'flowTolerance': flowTolerance,
        'pressureTolerance': pressureTolerance,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    final def = AppSettings();
    return AppSettings(
      baseUrl: j['baseUrl'] as String? ?? def.baseUrl,
      tokenHeader: j['tokenHeader'] as String? ?? def.tokenHeader,
      tokenPrefix: j['tokenPrefix'] as String? ?? def.tokenPrefix,
      timeoutSec: (j['timeoutSec'] as num?)?.toInt() ?? def.timeoutSec,
      seed: (j['seed'] as num?)?.toInt(),
      flowTolerance: (j['flowTolerance'] as num?)?.toDouble() ?? def.flowTolerance,
      pressureTolerance:
          (j['pressureTolerance'] as num?)?.toDouble() ?? def.pressureTolerance,
    );
  }
}

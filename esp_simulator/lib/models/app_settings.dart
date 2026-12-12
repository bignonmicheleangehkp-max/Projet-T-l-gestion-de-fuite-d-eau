class AppSettings {
  AppSettings({
    this.baseUrl = 'http://10.0.2.2:8000/api/measurements/',
    this.tokenHeader = 'X-Device-Token',
    this.tokenPrefix = '',
    this.timeoutSec = 10,
  });

  /// URL complete de l'endpoint (equivalent de serverName dans le sketch ESP32).
  String baseUrl;

  /// Nom de l'en-tete HTTP qui porte le token.
  String tokenHeader;

  /// Prefixe optionnel, ex. "Bearer " (avec l'espace) pour l'en-tete Authorization.
  String tokenPrefix;
  int timeoutSec;

  Map<String, dynamic> toJson() => {
        'baseUrl': baseUrl,
        'tokenHeader': tokenHeader,
        'tokenPrefix': tokenPrefix,
        'timeoutSec': timeoutSec,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        baseUrl: j['baseUrl'] as String? ?? AppSettings().baseUrl,
        tokenHeader: j['tokenHeader'] as String? ?? 'X-Device-Token',
        tokenPrefix: j['tokenPrefix'] as String? ?? '',
        timeoutSec: (j['timeoutSec'] as num?)?.toInt() ?? 10,
      );
}

class LogEntry {
  LogEntry({
    required this.time,
    required this.deviceName,
    required this.message,
    required this.ok,
    this.statusCode,
    this.isEvent = false,
  });

  final DateTime time;
  final String deviceName;
  final String message;
  final bool ok;
  final int? statusCode;

  /// true pour les lignes « *** événement *** » du script (fuite, coupure…).
  final bool isEvent;
}

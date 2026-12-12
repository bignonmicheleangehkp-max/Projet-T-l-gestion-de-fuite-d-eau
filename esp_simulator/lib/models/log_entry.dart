class LogEntry {
  LogEntry({
    required this.time,
    required this.deviceName,
    required this.message,
    required this.ok,
    this.statusCode,
  });

  final DateTime time;
  final String deviceName;
  final String message;
  final bool ok;
  final int? statusCode;
}

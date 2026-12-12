import 'dart:math';

String two(int n) => n.toString().padLeft(2, '0');

String hms(DateTime t) => '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';

/// Masque un token : ne garde que les 4 derniers caracteres.
String maskToken(String token) {
  if (token.isEmpty) return 'Aucun token';
  if (token.length <= 4) return '••••';
  return '••••••••${token.substring(token.length - 4)}';
}

/// Genere un token aleatoire (hexadecimal) cryptographiquement sur.
String generateToken([int bytes = 16]) {
  final rng = Random.secure();
  return List.generate(
    bytes,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

String fmtNum(num? v, String unit) =>
    v == null ? '--' : '${v.toStringAsFixed(2)} $unit';

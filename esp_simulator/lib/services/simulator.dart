import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/esp_device.dart';
import '../models/log_entry.dart';
import 'api_client.dart';
import 'storage_service.dart';

class DeviceStats {
  Map<String, dynamic>? lastPayload;
  int? lastStatus;
  String? lastError;
  DateTime? lastSentAt;
  int sent = 0;
  int ok = 0;
  int failed = 0;
}

/// Moteur de simulation : un timer par ESP32 demarre, chacun envoyant des
/// mesures generees avec son propre token.
class Simulator extends ChangeNotifier {
  Simulator(this._storage, this._api);

  final StorageService _storage;
  final ApiClient _api;

  final List<EspDevice> devices = [];
  final List<LogEntry> logs = [];
  AppSettings settings = AppSettings();
  bool loaded = false;

  final Map<String, Timer> _timers = {};
  final Map<String, DeviceStats> _stats = {};
  final Set<String> _inFlight = {};
  final Random _rng = Random();

  // ---------- Initialisation ----------

  Future<void> init() async {
    final loadedDevices = await _storage.loadDevices();
    devices
      ..clear()
      ..addAll(loadedDevices);
    settings = await _storage.loadSettings();
    loaded = true;
    notifyListeners();
  }

  // ---------- Acces ----------

  bool isRunning(String id) => _timers.containsKey(id);
  int get runningCount => _timers.length;

  DeviceStats statsOf(String id) => _stats.putIfAbsent(id, DeviceStats.new);

  EspDevice? _find(String id) {
    for (final d in devices) {
      if (d.id == id) return d;
    }
    return null;
  }

  // ---------- CRUD ----------

  Future<void> addDevice(EspDevice d) async {
    devices.add(d);
    await _storage.saveDevices(devices);
    notifyListeners();
  }

  Future<void> updateDevice(EspDevice d) async {
    final i = devices.indexWhere((e) => e.id == d.id);
    if (i < 0) return;
    devices[i] = d;
    if (isRunning(d.id)) {
      _timers.remove(d.id)?.cancel();
      _startTimer(d.id);
    }
    await _storage.saveDevices(devices);
    notifyListeners();
  }

  Future<void> removeDevice(String id) async {
    _timers.remove(id)?.cancel();
    devices.removeWhere((d) => d.id == id);
    _stats.remove(id);
    await _storage.saveDevices(devices);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings s) async {
    settings = s;
    await _storage.saveSettings(s);
    notifyListeners();
  }

  // ---------- Demarrage / arret ----------

  void _startTimer(String id) {
    final d = _find(id);
    if (d == null) return;
    final secs = d.intervalSec < 1 ? 1 : d.intervalSec;
    _timers[id] = Timer.periodic(Duration(seconds: secs), (_) => _send(id));
  }

  void start(String id) {
    if (isRunning(id) || _find(id) == null) return;
    _startTimer(id);
    _send(id); // premier envoi immediat
    notifyListeners();
  }

  void stop(String id) {
    _timers.remove(id)?.cancel();
    notifyListeners();
  }

  void startAll() {
    for (final d in devices) {
      if (!isRunning(d.id)) {
        _startTimer(d.id);
        _send(d.id);
      }
    }
    notifyListeners();
  }

  void stopAll() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    notifyListeners();
  }

  Future<void> sendOnce(String id) => _send(id);

  void clearLogs() {
    logs.clear();
    notifyListeners();
  }

  // ---------- Envoi ----------

  Future<void> _send(String id) async {
    final d = _find(id);
    if (d == null) {
      _timers.remove(id)?.cancel();
      return;
    }
    if (_inFlight.contains(id)) return;
    _inFlight.add(id);

    final payload = buildPayload(d);
    final res = await _api.post(settings: settings, device: d, payload: payload);
    _inFlight.remove(id);

    if (_find(id) == null) return; // supprime pendant l'envoi

    final s = statsOf(id);
    s
      ..lastPayload = payload
      ..lastStatus = res.statusCode
      ..lastError = res.error
      ..lastSentAt = DateTime.now()
      ..sent += 1;
    if (res.ok) {
      s.ok += 1;
    } else {
      s.failed += 1;
    }

    logs.insert(
      0,
      LogEntry(
        time: DateTime.now(),
        deviceName: d.name,
        message: _describe(res),
        ok: res.ok,
        statusCode: res.statusCode,
      ),
    );
    if (logs.length > 300) logs.removeLast();

    notifyListeners();
  }

  String _describe(SendResult r) {
    if (r.error != null) return 'Erreur réseau : ${r.error}';
    final code = r.statusCode;
    if (r.ok) return 'Accepté ($code)';
    if (code == 401 || code == 403) {
      return 'Refusé ($code) : token invalide ou absent';
    }
    final body = r.body.length > 120 ? '${r.body.substring(0, 120)}…' : r.body;
    return 'Erreur $code : $body';
  }

  // ---------- Generation des mesures ----------

  /// Meme format JSON que le sketch ESP32 :
  /// site, pressure_1, pressure_2, flow_rate_1, flow_rate_2
  Map<String, dynamic> buildPayload(EspDevice d) {
    final t = DateTime.now().millisecondsSinceEpoch / 1000.0;

    double wave(double base, double phase, double amp) =>
        base * (1 + amp * sin(t / 25 + phase));
    double noise(double base, double pct) =>
        base * pct * (_rng.nextDouble() * 2 - 1);

    var f1 = wave(d.baseFlow1, 0, 0.08);
    var f2 = wave(d.baseFlow2, 1.3, 0.08);
    var p1 = wave(d.basePressure1, 0.7, 0.03);
    var p2 = wave(d.basePressure2, 2.1, 0.03);

    switch (d.scenario) {
      case Scenario.normal:
        f1 += noise(d.baseFlow1, 0.03);
        f2 += noise(d.baseFlow2, 0.03);
        p1 += noise(d.basePressure1, 0.01);
        p2 += noise(d.basePressure2, 0.01);
      case Scenario.leak:
        f1 = f1 * 1.25 + noise(d.baseFlow1, 0.04);
        f2 = f2 * 1.4 + noise(d.baseFlow2, 0.04);
        p1 = p1 * 0.5 + noise(d.basePressure1, 0.03);
        p2 = p2 * 0.45 + noise(d.basePressure2, 0.03);
      case Scenario.stopped:
        f1 = 0;
        f2 = 0;
        p1 += noise(d.basePressure1, 0.01);
        p2 += noise(d.basePressure2, 0.01);
      case Scenario.noise:
        f1 += noise(d.baseFlow1, 0.35);
        f2 += noise(d.baseFlow2, 0.35);
        p1 += noise(d.basePressure1, 0.25);
        p2 += noise(d.basePressure2, 0.25);
        if (_rng.nextDouble() < 0.1) f1 *= 2.5;
        if (_rng.nextDouble() < 0.1) f2 *= 2.5;
    }

    double r2(double v) => (max(0.0, v) * 100).roundToDouble() / 100;

    return {
      'site': d.site,
      'pressure_1': d.hasPressure ? r2(p1) : null,
      'pressure_2': d.hasPressure ? r2(p2) : null,
      'flow_rate_1': r2(f1),
      'flow_rate_2': r2(f2),
    };
  }

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    super.dispose();
  }
}

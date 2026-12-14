import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/board_state.dart';
import '../models/esp_device.dart';
import '../models/log_entry.dart';
import '../models/measurement.dart';
import 'api_client.dart';
import 'server_rules.dart';
import 'storage_service.dart';

enum _Kind { normal, light, major, pressureOnly, flow1Null, flow2Null }

/// Séquence du « cycle complet » : création, pas de doublon, escalade,
/// pas de rétrogradation, résolution.
const _cycle = <_Kind>[
  _Kind.normal,
  _Kind.normal,
  _Kind.light,
  _Kind.light,
  _Kind.light,
  _Kind.major,
  _Kind.major,
  _Kind.major,
  _Kind.light,
  _Kind.normal,
  _Kind.normal,
  _Kind.normal,
];

/// Simule plusieurs cartes ESP32 : chacune a son état, son token, son timer et
/// envoie exactement la requête du firmware (une mesure JSON par POST).
class Simulator extends ChangeNotifier {
  Simulator(this._storage, this._api);

  final StorageService _storage;
  final ApiClient _api;

  final List<EspDevice> devices = [];
  final List<LogEntry> logs = [];
  AppSettings settings = AppSettings();
  bool loaded = false;

  final Map<String, Timer> _timers = {};
  final Map<String, BoardState> _boards = {};
  final Set<String> _inFlight = {};
  Random _rng = Random();

  // ---------- Initialisation ----------

  Future<void> init() async {
    final loadedDevices = await _storage.loadDevices();
    devices
      ..clear()
      ..addAll(loadedDevices);
    settings = await _storage.loadSettings();
    _seed();
    loaded = true;
    notifyListeners();
  }

  void _seed() {
    _rng = settings.seed == null ? Random() : Random(settings.seed);
  }

  // ---------- Accès ----------

  bool isRunning(String id) => _timers.containsKey(id);
  int get runningCount => _timers.length;

  BoardState boardOf(String id) => _boards.putIfAbsent(id, BoardState.new);

  EspDevice? find(String id) {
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
    _boards.remove(id);
    await _storage.saveDevices(devices);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings s) async {
    settings = s;
    _seed();
    await _storage.saveSettings(s);
    notifyListeners();
  }

  /// Remet à zéro l'état d'alerte simulé (ex. après avoir vidé la base).
  void resetExpected(String id) {
    final b = boardOf(id);
    b
      ..openAlert = null
      ..lastExpected = null
      ..created = 0
      ..escalated = 0
      ..resolved = 0;
    notifyListeners();
  }

  // ---------- Démarrage / arrêt ----------

  void _startTimer(String id) {
    final d = find(id);
    if (d == null) return;
    final ms = max(100, (d.intervalSec * 1000).round());
    _timers[id] = Timer.periodic(Duration(milliseconds: ms), (_) => _tick(id));
  }

  void start(String id) {
    if (isRunning(id) || find(id) == null) return;
    _startTimer(id);
    _tick(id); // première mesure immédiate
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
        _tick(d.id);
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

  /// Une mesure immédiate (même si la carte est arrêtée).
  Future<void> sendOnce(String id) => _tick(id);

  void clearLogs() {
    logs.clear();
    notifyListeners();
  }

  // ---------- Commandes du panneau ----------

  bool command(String id, String action) {
    final d = find(id);
    if (d == null) return false;
    final b = boardOf(id);
    switch (action) {
      case 'normal':
        b.situation = Situation.normal;
        b.leakLeft = null;
        b.cycleStep = 0;
        b.outage = false;
        b.outageLeft = null;
        b.sensorFault = false;
        _event(d, 'RÉPARATION : retour à la normale');
      case 'fuite_legere':
        b.situation = Situation.light;
        b.leakLeft = null;
        _event(d, 'FUITE LÉGÈRE déclenchée');
      case 'fuite_majeure':
        b.situation = Situation.major;
        b.leakLeft = null;
        _event(d, 'FUITE MAJEURE déclenchée');
      case 'pression_seule':
        b.situation = Situation.pressureOnly;
        b.leakLeft = null;
        _event(d, 'CHUTE DE PRESSION SEULE déclenchée (aucune alerte attendue)');
      case 'debit1_null':
        b.situation = Situation.flow1Null;
        b.leakLeft = null;
        _event(d, 'DÉBIT 1 ABSENT (flow_rate_1 = null) : mesures ignorées');
      case 'debit2_null':
        b.situation = Situation.flow2Null;
        b.leakLeft = null;
        _event(d, 'DÉBIT 2 ABSENT (flow_rate_2 = null) : mesures ignorées');
      case 'cycle':
        b.situation = Situation.cycle;
        b.leakLeft = null;
        b.cycleStep = 0;
        _event(d, 'CYCLE COMPLET démarré (création → escalade → résolution)');
      case 'coupure_on':
        b.outage = true;
        b.outageLeft = null;
        _event(d, 'COUPURE RÉSEAU : WiFi perdu, envois annulés (mesures perdues)');
      case 'coupure_off':
        b.outage = false;
        b.outageLeft = null;
        _event(d, 'RÉSEAU RÉTABLI : les envois reprennent');
      case 'capteur_on':
        b.sensorFault = true;
        _event(d, 'CAPTEURS DE PRESSION DÉFAILLANTS (pressions = null)');
      case 'capteur_off':
        b.sensorFault = false;
        _event(d, 'Capteurs de pression réparés');
      case 'mode_aleatoire':
        d.randomMode = true;
        _event(d, 'MODE ALÉATOIRE activé');
        _storage.saveDevices(devices);
      case 'mode_manuel':
        d.randomMode = false;
        _event(d, 'MODE MANUEL activé');
        _storage.saveDevices(devices);
      default:
        return false;
    }
    notifyListeners();
    return true;
  }

  /// Applique une commande à toutes les cartes.
  void commandAll(String action) {
    for (final d in List.of(devices)) {
      command(d.id, action);
    }
  }

  /// Situation « valeurs manuelles » (null = capteur absent).
  void setManual(String id, double? f1, double? f2, double? p1, double? p2) {
    final d = find(id);
    if (d == null) return;
    final b = boardOf(id);
    b
      ..situation = Situation.manual
      ..leakLeft = null
      ..manualFlow1 = f1
      ..manualFlow2 = f2
      ..manualPressure1 = p1
      ..manualPressure2 = p2;
    String f(double? v) => v == null ? 'null' : '$v';
    _event(d,
        'VALEURS MANUELLES : D1=${f(f1)} D2=${f(f2)} P1=${f(p1)} P2=${f(p2)}');
    notifyListeners();
  }

  // ---------- Journal ----------

  void _addLog(LogEntry e) {
    logs.insert(0, e);
    if (logs.length > 500) logs.removeLast();
  }

  void _event(EspDevice d, String msg) {
    _addLog(LogEntry(
      time: DateTime.now(),
      deviceName: d.name,
      message: msg,
      ok: true,
      isEvent: true,
    ));
  }

  // ---------- Une mesure (loop() du firmware) ----------

  Future<void> _tick(String id) async {
    final d = find(id);
    if (d == null) {
      _timers.remove(id)?.cancel();
      return;
    }
    // Le firmware est bloqué pendant un POST : pas de nouvelle mesure.
    if (_inFlight.contains(id)) return;

    final b = boardOf(id);
    final m = _advance(d, b);
    final ft = settings.flowTolerance;
    // updateIndicators() : leak = flow_rate1 < flow_rate2 - FLOW_TOLERANCE
    b.leakFlag = m.flow1 != null && m.flow2 != null && m.flow1! < m.flow2! - ft;

    final ExpectedResult exp;
    final String tag;
    if (b.outage) {
      // sendData() : « WiFi non connecte, envoi annule », lastHttpCode = -1
      b.lastHttpCode = -1;
      b.lastError = 'WiFi non connecté';
      b.cancelled += 1;
      tag = 'WiFi non connecté, envoi annulé';
      exp = ExpectedResult(Effect.notSent, b.openAlert,
          'Mesure non envoyée : rien ne change côté serveur');
    } else {
      final res = await _post(d, m);
      if (find(id) == null) return; // supprimé pendant l'envoi
      b.lastHttpCode = res.statusCode ?? -1;
      b.lastError = res.error;
      b.lastSentAt = DateTime.now();
      if (res.ok) {
        b.sent += 1;
        exp = ServerRules.apply(b.openAlert, ServerRules.evaluate(m, settings));
        b.openAlert = exp.openAfter;
        switch (exp.effect) {
          case Effect.created:
            b.created += 1;
          case Effect.escalated:
            b.escalated += 1;
          case Effect.resolved:
            b.resolved += 1;
          default:
            break;
        }
      } else {
        b.failed += 1;
        exp = ExpectedResult(Effect.rejected, b.openAlert,
            'Non évaluée : requête refusée ou en échec');
      }
      tag = _describe(res);
    }
    b.lastExpected = exp;
    b.lastTag = tag;

    String f(double? v) => v == null ? '--' : v.toStringAsFixed(2);
    _addLog(LogEntry(
      time: DateTime.now(),
      deviceName: d.name,
      message: 'D1=${f(m.flow1)} D2=${f(m.flow2)} P1=${f(m.pressure1)} '
          'P2=${f(m.pressure2)} | ${b.etatLabel} | $tag · attendu : ${exp.text}',
      ok: !b.outage && b.lastHttpCode >= 200 && b.lastHttpCode < 300,
      statusCode: b.lastHttpCode,
    ));
    notifyListeners();
  }

  Future<SendResult> _post(EspDevice d, Measurement m) async {
    _inFlight.add(d.id);
    try {
      return await _api.post(settings: settings, device: d, payload: m.toJson());
    } finally {
      _inFlight.remove(d.id);
    }
  }

  String _describe(SendResult r) {
    if (r.error != null) return 'Serveur injoignable (code -1) : ${r.error}';
    final code = r.statusCode;
    if (code == 201) return 'HTTP 201';
    if (r.ok) return 'HTTP $code (le firmware attend 201 : LED rouge)';
    if (code == 401 || code == 403) return 'HTTP $code : token refusé';
    final body = r.body.length > 120 ? '${r.body.substring(0, 120)}…' : r.body;
    return 'HTTP $code $body';
  }

  // ---------- Génération des mesures ----------

  double _gauss(double sigma) {
    final u1 = 1.0 - _rng.nextDouble();
    final u2 = _rng.nextDouble();
    return sigma * sqrt(-2.0 * log(u1)) * cos(2 * pi * u2);
  }

  double _uni(double a, double b) => a + (b - a) * _rng.nextDouble();

  Measurement _advance(EspDevice d, BoardState b) {
    b.t += 1;

    // --- fuite aléatoire (mode aléatoire) ---
    if (b.situation == Situation.normal) {
      if (d.randomMode && _rng.nextDouble() < d.leakProbPct / 100) {
        b.situation = _rng.nextInt(3) < 2 ? Situation.light : Situation.major;
        b.leakLeft = 15 + _rng.nextInt(31); // 15 à 45 mesures
        final nom = b.situation == Situation.light ? 'LÉGÈRE' : 'MAJEURE';
        _event(d, 'Fuite $nom aléatoire (~${b.leakLeft} mesures)');
      }
    } else if (b.leakLeft != null) {
      b.leakLeft = b.leakLeft! - 1;
      if (b.situation == Situation.light && _rng.nextDouble() < 0.04) {
        b.situation = Situation.major;
        _event(d, "La fuite s'AGGRAVE : fuite MAJEURE");
      }
      if (b.leakLeft! <= 0) {
        b.situation = Situation.normal;
        b.leakLeft = null;
        _event(d, 'Réparation : retour à la normale');
      }
    }

    // --- coupure réseau ---
    if (b.outage) {
      if (b.outageLeft != null) {
        b.outageLeft = b.outageLeft! - 1;
        if (b.outageLeft! <= 0) {
          b.outage = false;
          b.outageLeft = null;
          _event(d, 'Réseau de retour : les envois reprennent');
        }
      }
    } else if (d.randomMode && _rng.nextDouble() < d.outageProbPct / 100) {
      b.outage = true;
      b.outageLeft = 8 + _rng.nextInt(18); // 8 à 25 mesures
      _event(d, 'COUPURE RÉSEAU aléatoire (~${b.outageLeft} mesures)');
    }

    final m = b.situation == Situation.manual
        ? _manual(d, b)
        : _generate(d, b, _kindFor(b));

    b.last = m;
    final f1 = m.flow1;
    final f2 = m.flow2;
    b.ecart = (f1 != null && f2 != null && f2 > 0.1) ? (f2 - f1) / f2 * 100 : 0;
    return m;
  }

  Measurement _manual(EspDevice d, BoardState b) {
    double? r2(double? v) => v == null ? null : (v * 100).roundToDouble() / 100;
    return Measurement(
      site: d.site,
      pressure1: r2(b.manualPressure1),
      pressure2: r2(b.manualPressure2),
      flow1: r2(b.manualFlow1),
      flow2: r2(b.manualFlow2),
    );
  }

  _Kind _kindFor(BoardState b) {
    switch (b.situation) {
      case Situation.light:
        return _Kind.light;
      case Situation.major:
        return _Kind.major;
      case Situation.pressureOnly:
        return _Kind.pressureOnly;
      case Situation.flow1Null:
        return _Kind.flow1Null;
      case Situation.flow2Null:
        return _Kind.flow2Null;
      case Situation.cycle:
        {
          final n = b.cycleStep;
          b.cycleStep = n + 1;
          return _cycle[n % _cycle.length];
        }
      case Situation.normal:
      case Situation.manual:
        return _Kind.normal;
    }
  }

  /// Capteur 2 = amont, capteur 1 = aval (comme le firmware : fuite <=>
  /// flow_rate_1 < flow_rate_2 - tolérance). Les écarts sont calculés pour que
  /// le résultat soit toujours déterministe, quelles que soient les tolérances.
  Measurement _generate(EspDevice d, BoardState b, _Kind kind) {
    final ft = settings.flowTolerance;
    final pt = settings.pressureTolerance;

    var f2 = max(d.baseFlow + 0.25 * sin(b.t / 25) + _gauss(0.07), 0.0);
    var p2 = max(d.basePressure + 0.05 * sin(b.t / 40) + _gauss(0.04), 0.0);

    // Pertes saines : toujours sous les tolérances.
    var fLoss = min(f2 * _uni(0.0, 0.02), 0.6 * ft);
    var pLoss = min(p2 * _uni(0.01, 0.02), 0.6 * pt);

    switch (kind) {
      case _Kind.light:
        fLoss = max(f2 * _uni(0.12, 0.18), ft + 0.2 + _uni(0.0, 0.2));
      case _Kind.major:
        fLoss = max(f2 * _uni(0.30, 0.40), 2 * ft + 0.3);
        pLoss = max(p2 - _uni(0.5, 0.9), pt + 0.15);
      case _Kind.pressureOnly:
        pLoss = max(p2 - _uni(0.5, 0.9), pt + 0.15);
      case _Kind.normal:
      case _Kind.flow1Null:
      case _Kind.flow2Null:
        break;
    }

    // Garder des valeurs positives sans casser l'écart voulu.
    if (fLoss > ft) f2 = max(f2, fLoss + 0.1);
    if (pLoss > pt) p2 = max(p2, pLoss + 0.05);
    final f1 = f2 - fLoss;
    final p1 = p2 - pLoss;

    double r2(double v) => (max(0.0, v) * 100).roundToDouble() / 100;
    final withPressure = d.hasPressure && !b.sensorFault;

    return Measurement(
      site: d.site,
      pressure1: withPressure ? r2(p1) : null,
      pressure2: withPressure ? r2(p2) : null,
      flow1: kind == _Kind.flow1Null ? null : r2(f1),
      flow2: kind == _Kind.flow2Null ? null : r2(f2),
    );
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

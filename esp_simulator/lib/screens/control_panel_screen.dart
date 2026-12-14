import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/board_state.dart';
import '../models/measurement.dart';
import '../services/server_rules.dart';
import '../services/simulator.dart';

/// Panneau de contrôle d'une carte (équivalent du panneau web du script),
/// avec les voyants du firmware (LED, buzzer, écran) et le résultat attendu.
class ControlPanelScreen extends StatelessWidget {
  const ControlPanelScreen({super.key, required this.sim, required this.deviceId});

  final Simulator sim;
  final String deviceId;

  static const _ok = Color(0xFF2ECC8F);
  static const _warn = Color(0xFFF5A524);
  static const _bad = Color(0xFFFF6B6B);
  static const _blue = Color(0xFF38BDF8);
  static const _viol = Color(0xFFA78BFA);

  Future<void> _editManual(BuildContext context, BoardState b) async {
    final r = await showDialog<List<double?>>(
      context: context,
      builder: (_) => _ManualDialog(
        settings: sim.settings,
        f1: b.manualFlow1,
        f2: b.manualFlow2,
        p1: b.manualPressure1,
        p2: b.manualPressure2,
      ),
    );
    if (r != null) sim.setManual(deviceId, r[0], r[1], r[2], r[3]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sim,
      builder: (context, _) {
        final d = sim.find(deviceId);
        if (d == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Panneau de contrôle')),
            body: const Center(child: Text('Cet appareil a été supprimé.')),
          );
        }
        final b = sim.boardOf(deviceId);
        final running = sim.isRunning(deviceId);
        final m = b.last;
        final exp = b.lastExpected;
        final open = b.openAlert;

        void cmd(String a) => sim.command(deviceId, a);

        return Scaffold(
          appBar: AppBar(
            title: Text(d.name),
            actions: [
              IconButton(
                tooltip: running ? 'Arrêter' : 'Démarrer',
                icon: Icon(running ? Icons.pause_circle : Icons.play_circle),
                onPressed: () {
                  if (running) {
                    sim.stop(deviceId);
                  } else {
                    sim.start(deviceId);
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // --- État actuel ---
              _Section(
                title: 'État actuel',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _chip('Envoi', running ? 'en cours' : 'arrêté'),
                        _chip('Mode', d.randomMode ? 'aléatoire' : 'manuel'),
                        _chip('Situation', b.etatLabel),
                        _chip('Liaison', b.outage ? 'COUPÉE' : 'ok'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _grid([
                      _Value('Débit 1 (aval)', m?.flow1),
                      _Value('Débit 2 (amont)', m?.flow2),
                      _Value('Pression 1 (aval)', m?.pressure1),
                      _Value('Pression 2 (amont)', m?.pressure2),
                    ]),
                    const SizedBox(height: 12),
                    Text('Écart amont/aval : '
                        '${m == null ? '--' : '${b.ecart.toStringAsFixed(1)} %'}'),
                    Text('Envois OK : ${b.sent} · KO : ${b.failed} · '
                        'annulés (WiFi coupé) : ${b.cancelled}'),
                    if (b.lastTag.isNotEmpty) Text('Dernier envoi : ${b.lastTag}'),
                  ],
                ),
              ),

              // --- Voyants de la carte ---
              _Section(
                title: 'Voyants de la carte (firmware)',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _chip('LED', b.ledGreen ? 'VERTE' : 'ROUGE'),
                    _chip('Buzzer', b.leakFlag ? 'bip (fuite)' : 'muet'),
                    _chip('Écran', b.leakFlag ? '!! FUITE !!' : 'Etat: normal'),
                    _chip('WiFi', b.outage ? 'KO' : 'OK'),
                    _chip('HTTP', '${b.lastHttpCode}'),
                  ],
                ),
              ),

              // --- Résultat attendu côté serveur ---
              _Section(
                title: 'Résultat attendu côté serveur',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exp?.text ?? 'Aucune mesure envoyée pour le moment'),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(open == null
                              ? 'Aucune alerte ouverte (simulée)'
                              : 'Alerte ouverte (simulée) : ${open.label}'),
                        ),
                        IconButton(
                          tooltip: "Réinitialiser l'état d'alerte simulé",
                          icon: const Icon(Icons.restart_alt),
                          onPressed: () => sim.resetExpected(deviceId),
                        ),
                      ],
                    ),
                    Text(
                      'Alertes : créées ${b.created} · escaladées ${b.escalated} '
                      '· résolues ${b.resolved}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),

              // --- Fuites ---
              _Section(
                title: 'Fuites',
                child: _grid([
                  _CmdButton(
                      '✅ Tout normal / Réparer',
                      _ok,
                      b.situation == Situation.normal &&
                          !b.outage &&
                          !b.sensorFault,
                      () => cmd('normal')),
                  _CmdButton('💧 Fuite légère (ALERTE)', _warn,
                      b.situation == Situation.light, () => cmd('fuite_legere')),
                  _CmdButton('🚨 Fuite majeure (CRITIQUE)', _bad,
                      b.situation == Situation.major, () => cmd('fuite_majeure')),
                ]),
              ),

              // --- Cas particuliers du backend ---
              _Section(
                title: 'Autres cas du backend',
                child: _grid([
                  _CmdButton('📉 Chute de pression seule', _warn,
                      b.situation == Situation.pressureOnly,
                      () => cmd('pression_seule')),
                  _CmdButton('∅ Débit 1 absent (null)', _viol,
                      b.situation == Situation.flow1Null,
                      () => cmd('debit1_null')),
                  _CmdButton('∅ Débit 2 absent (null)', _viol,
                      b.situation == Situation.flow2Null,
                      () => cmd('debit2_null')),
                  _CmdButton('🔁 Cycle complet', _blue,
                      b.situation == Situation.cycle, () => cmd('cycle')),
                  _CmdButton('✏️ Valeurs manuelles…', _blue,
                      b.situation == Situation.manual,
                      () => _editManual(context, b)),
                ]),
              ),

              // --- Réseau et capteurs ---
              _Section(
                title: 'Réseau et capteurs',
                child: _grid([
                  _CmdButton('📡 Couper le réseau (envois annulés)', _blue,
                      b.outage, () => cmd('coupure_on')),
                  _CmdButton('🔌 Rétablir le réseau', _blue, !b.outage,
                      () => cmd('coupure_off')),
                  _CmdButton('🛠 Pressions défaillantes (null)', _viol,
                      b.sensorFault, () => cmd('capteur_on')),
                  _CmdButton('✔ Pressions réparées', _viol, !b.sensorFault,
                      () => cmd('capteur_off')),
                ]),
              ),

              // --- Mode ---
              _Section(
                title: 'Mode',
                child: _grid([
                  _CmdButton('🎛 Manuel (je décide)', _ok, !d.randomMode,
                      () => cmd('mode_manuel')),
                  _CmdButton('🎲 Aléatoire (au hasard)', _warn, d.randomMode,
                      () => cmd('mode_aleatoire')),
                ]),
              ),

              if (m != null)
                _Section(
                  title: 'Dernier JSON envoyé',
                  child: SelectableText(
                    const JsonEncoder.withIndent('  ').convert(m.toJson()),
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _chip(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$label : '),
          TextSpan(
              text: value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ])),
      );

  /// 4 colonnes sur grand écran, 2 sur téléphone.
  Widget _grid(List<Widget> children) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 640 ? min(children.length, 4) : 2;
      const gap = 10.0;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final ch in children) SizedBox(width: w, child: ch)],
      );
    });
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      letterSpacing: 1.2,
                      color: Theme.of(context).hintColor,
                    )),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.label, this.value);

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(
            value == null ? 'null' : value!.toStringAsFixed(2),
            style: const TextStyle(
                fontFamily: 'monospace', fontSize: 24, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _CmdButton extends StatelessWidget {
  const _CmdButton(this.label, this.color, this.active, this.onTap);

  final String label;
  final Color color;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: active ? color : Theme.of(context).dividerColor,
            width: active ? 2.5 : 1.5,
          ),
          backgroundColor: active ? color.withAlpha(45) : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

/// Saisie des valeurs manuelles (champ vide = null) avec verdict en direct.
class _ManualDialog extends StatefulWidget {
  const _ManualDialog({
    required this.settings,
    required this.f1,
    required this.f2,
    required this.p1,
    required this.p2,
  });

  final AppSettings settings;
  final double? f1;
  final double? f2;
  final double? p1;
  final double? p2;

  @override
  State<_ManualDialog> createState() => _ManualDialogState();
}

class _ManualDialogState extends State<_ManualDialog> {
  late final TextEditingController _f1;
  late final TextEditingController _f2;
  late final TextEditingController _p1;
  late final TextEditingController _p2;

  String _txt(double? v) => v == null ? '' : '$v';

  @override
  void initState() {
    super.initState();
    _f1 = TextEditingController(text: _txt(widget.f1));
    _f2 = TextEditingController(text: _txt(widget.f2));
    _p1 = TextEditingController(text: _txt(widget.p1));
    _p2 = TextEditingController(text: _txt(widget.p2));
  }

  @override
  void dispose() {
    for (final c in [_f1, _f2, _p1, _p2]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _opt(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Widget _field(String label, TextEditingController c) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true, signed: true),
          decoration: InputDecoration(
            labelText: label,
            hintText: 'null',
            border: const OutlineInputBorder(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Valeurs manuelles'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Champ vide = null (capteur absent).'),
            const SizedBox(height: 10),
            _field('Débit 1 aval (flow_rate_1)', _f1),
            _field('Débit 2 amont (flow_rate_2)', _f2),
            _field('Pression 1 aval (pressure_1)', _p1),
            _field('Pression 2 amont (pressure_2)', _p2),
            ListenableBuilder(
              listenable: Listenable.merge([_f1, _f2, _p1, _p2]),
              builder: (context, _) {
                final v = ServerRules.evaluate(
                  Measurement(
                    site: '',
                    flow1: _opt(_f1),
                    flow2: _opt(_f2),
                    pressure1: _opt(_p1),
                    pressure2: _opt(_p2),
                  ),
                  widget.settings,
                );
                return Text(
                  'Verdict du serveur : ${ServerRules.describe(v)}\n'
                  'Tolérances : débit ${widget.settings.flowTolerance} · '
                  'pression ${widget.settings.pressureTolerance}',
                  style: Theme.of(context).textTheme.bodySmall,
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler')),
        FilledButton(
          onPressed: () => Navigator.pop(
              context, <double?>[_opt(_f1), _opt(_f2), _opt(_p1), _opt(_p2)]),
          child: const Text('Appliquer'),
        ),
      ],
    );
  }
}

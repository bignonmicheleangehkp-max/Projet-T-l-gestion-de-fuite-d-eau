import 'package:flutter/material.dart';

import '../models/board_state.dart';
import '../models/esp_device.dart';
import '../screens/control_panel_screen.dart';
import '../screens/device_form_screen.dart';
import '../services/server_rules.dart';
import '../services/simulator.dart';
import '../utils.dart';

class DeviceCard extends StatelessWidget {
  const DeviceCard({super.key, required this.sim, required this.device});

  final Simulator sim;
  final EspDevice device;

  Color _httpColor(BoardState b) {
    if (b.lastHttpCode == 0) return Colors.grey;
    if (b.lastHttpCode == 201) return Colors.green;
    if (b.lastHttpCode >= 200 && b.lastHttpCode < 300) return Colors.orange;
    if (b.lastHttpCode == 401 || b.lastHttpCode == 403) return Colors.red;
    return Colors.orange;
  }

  Color _effectColor(ExpectedResult r) {
    switch (r.effect) {
      case Effect.created:
      case Effect.escalated:
      case Effect.unchanged:
        return r.openAfter == Severity.critique ? Colors.red : Colors.orange;
      case Effect.resolved:
      case Effect.none:
        return Colors.green;
      case Effect.ignored:
      case Effect.notSent:
        return Colors.grey;
      case Effect.rejected:
        return Colors.red;
    }
  }

  Color _situationColor(BoardState b) {
    switch (b.situation) {
      case Situation.normal:
        return Colors.green;
      case Situation.light:
      case Situation.pressureOnly:
        return Colors.orange;
      case Situation.major:
        return Colors.red;
      case Situation.flow1Null:
      case Situation.flow2Null:
        return Colors.grey;
      case Situation.cycle:
      case Situation.manual:
        return Colors.blue;
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cet ESP32 ?'),
        content: Text('« ${device.name} » et son token seront supprimés.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) await sim.removeDevice(device.id);
  }

  @override
  Widget build(BuildContext context) {
    final running = sim.isRunning(device.id);
    final b = sim.boardOf(device.id);
    final m = b.last;
    final noToken = device.token.isEmpty;
    final exp = b.lastExpected;
    final open = b.openAlert;
    final sent = b.lastHttpCode != 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.circle,
                    size: 12, color: running ? Colors.green : Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    device.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Switch(
                  value: running,
                  onChanged: (v) {
                    if (v) {
                      sim.start(device.id);
                    } else {
                      sim.stop(device.id);
                    }
                  },
                ),
              ],
            ),
            Text('Site : ${device.site} · une mesure toutes les '
                '${fmtInterval(device.intervalSec)} s'),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.vpn_key,
                    size: 16, color: noToken ? Colors.red : Colors.grey),
                const SizedBox(width: 6),
                Text(
                  maskToken(device.token),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: noToken ? Colors.red : null,
                  ),
                ),
              ],
            ),
            if (device.useBadToken)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber, size: 16, color: Colors.orange),
                    SizedBox(width: 6),
                    Text("Faux token envoyé (test d'intrusion)",
                        style: TextStyle(color: Colors.orange)),
                  ],
                ),
              ),
            const SizedBox(height: 10),

            // --- Badges d'état (comme le panneau web) ---
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _Badge('Mode : ${device.randomMode ? 'aléatoire' : 'manuel'}',
                    Colors.blueGrey),
                _Badge('État : ${b.etatLabel}', _situationColor(b)),
                _Badge('Liaison : ${b.outage ? 'COUPÉE' : 'ok'}',
                    b.outage ? Colors.blue : Colors.green),
              ],
            ),
            const Divider(height: 22),

            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                _Metric('Débit 1 (aval)', fmtNum(m?.flow1, 'L/min')),
                _Metric('Débit 2 (amont)', fmtNum(m?.flow2, 'L/min')),
                _Metric('Pression 1', fmtNum(m?.pressure1, 'bar')),
                _Metric('Pression 2', fmtNum(m?.pressure2, 'bar')),
                _Metric('Écart', m == null ? '--' : '${b.ecart.toStringAsFixed(1)} %'),
              ],
            ),
            const SizedBox(height: 10),

            // --- Résultat attendu côté serveur ---
            if (exp != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: _effectColor(exp)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.rule, size: 18, color: _effectColor(exp)),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Attendu : ${exp.text}')),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  open == null
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                  size: 18,
                  color: open == null
                      ? Colors.grey
                      : (open == Severity.critique ? Colors.red : Colors.orange),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(open == null
                      ? 'Aucune alerte ouverte (simulée)'
                      : 'Alerte ouverte (simulée) : ${open.label}'),
                ),
                IconButton(
                  tooltip: "Réinitialiser l'état d'alerte simulé",
                  icon: const Icon(Icons.restart_alt, size: 20),
                  onPressed: () => sim.resetExpected(device.id),
                ),
              ],
            ),
            Row(
              children: [
                Chip(
                  avatar: Icon(Icons.circle, size: 12, color: _httpColor(b)),
                  label: Text(!sent
                      ? 'Rien envoyé'
                      : (b.lastHttpCode < 0
                          ? 'Pas de réseau (-1)'
                          : 'HTTP ${b.lastHttpCode}')),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'OK ${b.sent} · KO ${b.failed} · annulés ${b.cancelled}'
                    '${b.lastSentAt != null ? ' · ${hms(b.lastSentAt!)}' : ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // --- Raccourcis ---
            Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('Normal'),
                  selected: b.situation == Situation.normal &&
                      !b.outage &&
                      !b.sensorFault,
                  onSelected: (_) => sim.command(device.id, 'normal'),
                ),
                ChoiceChip(
                  label: const Text('Fuite légère'),
                  selected: b.situation == Situation.light,
                  onSelected: (_) => sim.command(device.id, 'fuite_legere'),
                ),
                ChoiceChip(
                  label: const Text('Fuite majeure'),
                  selected: b.situation == Situation.major,
                  onSelected: (_) => sim.command(device.id, 'fuite_majeure'),
                ),
              ],
            ),
            Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ControlPanelScreen(sim: sim, deviceId: device.id),
                    ),
                  ),
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Contrôle'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => sim.sendOnce(device.id),
                  icon: const Icon(Icons.send, size: 18),
                  label: const Text('Mesure'),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          DeviceFormScreen(sim: sim, device: device),
                    ),
                  ),
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Modifier'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13)),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

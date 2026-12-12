import 'package:flutter/material.dart';

import '../models/esp_device.dart';
import '../screens/device_form_screen.dart';
import '../services/simulator.dart';
import '../utils.dart';

class DeviceCard extends StatelessWidget {
  const DeviceCard({super.key, required this.sim, required this.device});

  final Simulator sim;
  final EspDevice device;

  Color _statusColor(DeviceStats st) {
    if (st.lastSentAt == null) return Colors.grey;
    final c = st.lastStatus;
    if (c != null && c >= 200 && c < 300) return Colors.green;
    if (c == 401 || c == 403) return Colors.red;
    return Colors.orange;
  }

  String _statusText(DeviceStats st) {
    if (st.lastSentAt == null) return 'Pas encore envoyé';
    if (st.lastError != null) return 'Erreur réseau';
    return 'HTTP ${st.lastStatus}';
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
    final st = sim.statsOf(device.id);
    final p = st.lastPayload;
    final color = _statusColor(st);
    final noToken = device.token.isEmpty;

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
            Text('Site : ${device.site} · toutes les ${device.intervalSec} s · '
                '${device.scenario.label}'),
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
                    Text('Faux token envoyé (test d\'intrusion)',
                        style: TextStyle(color: Colors.orange)),
                  ],
                ),
              ),
            const Divider(height: 24),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                _Metric('Débit 1', fmtNum(p?['flow_rate_1'] as num?, 'L/min')),
                _Metric('Débit 2', fmtNum(p?['flow_rate_2'] as num?, 'L/min')),
                _Metric('Pression 1', fmtNum(p?['pressure_1'] as num?, 'bar')),
                _Metric('Pression 2', fmtNum(p?['pressure_2'] as num?, 'bar')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Chip(
                  avatar: Icon(Icons.circle, size: 12, color: color),
                  label: Text(_statusText(st)),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Envoyés ${st.sent} · OK ${st.ok} · KO ${st.failed}'
                    '${st.lastSentAt != null ? ' · ${hms(st.lastSentAt!)}' : ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => sim.sendOnce(device.id),
                  icon: const Icon(Icons.send, size: 18),
                  label: const Text('Envoyer'),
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

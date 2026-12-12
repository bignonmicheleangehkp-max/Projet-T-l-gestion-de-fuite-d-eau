import 'package:flutter/material.dart';

import '../services/simulator.dart';
import '../widgets/device_card.dart';
import 'device_form_screen.dart';
import 'logs_screen.dart';
import 'settings_screen.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key, required this.sim});

  final Simulator sim;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sim,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
                'ESP32 simulés (${sim.runningCount}/${sim.devices.length} actifs)'),
            actions: [
              IconButton(
                tooltip: 'Tout démarrer',
                icon: const Icon(Icons.play_arrow),
                onPressed: sim.devices.isEmpty ? null : sim.startAll,
              ),
              IconButton(
                tooltip: 'Tout arrêter',
                icon: const Icon(Icons.stop),
                onPressed: sim.runningCount == 0 ? null : sim.stopAll,
              ),
              IconButton(
                tooltip: 'Journal',
                icon: const Icon(Icons.receipt_long),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => LogsScreen(sim: sim)),
                ),
              ),
              IconButton(
                tooltip: 'Réglages',
                icon: const Icon(Icons.settings),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SettingsScreen(sim: sim)),
                ),
              ),
            ],
          ),
          body: _body(context),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DeviceFormScreen(sim: sim)),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter un ESP32'),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context) {
    if (!sim.loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (sim.devices.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.memory, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'Aucun ESP32 simulé',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Ajoutez un appareil, donnez-lui son token, puis démarrez '
                'la simulation.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
      itemCount: sim.devices.length,
      itemBuilder: (context, i) =>
          DeviceCard(sim: sim, device: sim.devices[i]),
    );
  }
}

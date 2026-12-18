import 'package:flutter/material.dart';

import '../services/simulator.dart';
import '../utils.dart';

class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key, required this.sim});

  final Simulator sim;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sim,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Journal'),
            actions: [
              IconButton(
                tooltip: 'Vider',
                icon: const Icon(Icons.delete_sweep),
                onPressed: sim.logs.isEmpty ? null : sim.clearLogs,
              ),
            ],
          ),
          body: sim.logs.isEmpty
              ? const Center(child: Text('Aucune mesure pour le moment'))
              : ListView.separated(
                  itemCount: sim.logs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final e = sim.logs[i];
                    final IconData icon = e.isEvent
                        ? Icons.bolt
                        : (e.ok ? Icons.check_circle : Icons.error);
                    final Color color = e.isEvent
                        ? Colors.blue
                        : (e.ok ? Colors.green : Colors.orange);
                    return ListTile(
                      dense: true,
                      leading: Icon(icon, color: color),
                      title: Text(
                        e.isEvent ? '*** ${e.message} ***' : e.deviceName,
                        style: e.isEvent
                            ? const TextStyle(fontWeight: FontWeight.bold)
                            : null,
                      ),
                      subtitle: Text(e.isEvent
                          ? e.deviceName
                          : e.message),
                      trailing: Text(hms(e.time)),
                    );
                  },
                ),
        );
      },
    );
  }
}

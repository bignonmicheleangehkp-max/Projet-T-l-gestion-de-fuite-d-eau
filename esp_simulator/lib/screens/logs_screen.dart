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
            title: const Text('Journal des envois'),
            actions: [
              IconButton(
                tooltip: 'Vider',
                icon: const Icon(Icons.delete_sweep),
                onPressed: sim.logs.isEmpty ? null : sim.clearLogs,
              ),
            ],
          ),
          body: sim.logs.isEmpty
              ? const Center(child: Text('Aucun envoi pour le moment'))
              : ListView.separated(
                  itemCount: sim.logs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final e = sim.logs[i];
                    final denied = e.statusCode == 401 || e.statusCode == 403;
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        e.ok
                            ? Icons.check_circle
                            : (denied ? Icons.gpp_bad : Icons.error),
                        color: e.ok
                            ? Colors.green
                            : (denied ? Colors.red : Colors.orange),
                      ),
                      title: Text(e.deviceName),
                      subtitle: Text(e.message),
                      trailing: Text(hms(e.time)),
                    );
                  },
                ),
        );
      },
    );
  }
}

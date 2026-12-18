import 'package:flutter/material.dart';

import 'screens/devices_screen.dart';
import 'services/api_client.dart';
import 'services/simulator.dart';
import 'services/storage_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EspSimulatorApp());
}

class EspSimulatorApp extends StatefulWidget {
  const EspSimulatorApp({super.key});

  @override
  State<EspSimulatorApp> createState() => _EspSimulatorAppState();
}

class _EspSimulatorAppState extends State<EspSimulatorApp> {
  late final Simulator _sim;

  @override
  void initState() {
    super.initState();
    _sim = Simulator(StorageService(), ApiClient());
    _sim.init();
  }

  @override
  void dispose() {
    _sim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Simulateur ESP32',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: DevicesScreen(sim: _sim),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/esp_device.dart';
import '../services/simulator.dart';
import '../utils.dart';

class DeviceFormScreen extends StatefulWidget {
  const DeviceFormScreen({super.key, required this.sim, this.device});

  final Simulator sim;
  final EspDevice? device; // null => création

  @override
  State<DeviceFormScreen> createState() => _DeviceFormScreenState();
}

class _DeviceFormScreenState extends State<DeviceFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _site;
  late final TextEditingController _token;
  late final TextEditingController _interval;
  late final TextEditingController _f1;
  late final TextEditingController _f2;
  late final TextEditingController _p1;
  late final TextEditingController _p2;

  late bool _hasPressure;
  late bool _badToken;
  late Scenario _scenario;
  bool _showToken = false;

  bool get _editing => widget.device != null;

  @override
  void initState() {
    super.initState();
    final d = widget.device;
    final n = widget.sim.devices.length + 1;
    _name = TextEditingController(text: d?.name ?? 'ESP32 #$n');
    _site = TextEditingController(text: d?.site ?? 'Site_$n');
    _token = TextEditingController(text: d?.token ?? '');
    _interval = TextEditingController(text: '${d?.intervalSec ?? 10}');
    _f1 = TextEditingController(text: '${d?.baseFlow1 ?? 12}');
    _f2 = TextEditingController(text: '${d?.baseFlow2 ?? 8}');
    _p1 = TextEditingController(text: '${d?.basePressure1 ?? 3.5}');
    _p2 = TextEditingController(text: '${d?.basePressure2 ?? 3.2}');
    _hasPressure = d?.hasPressure ?? true;
    _badToken = d?.useBadToken ?? false;
    _scenario = d?.scenario ?? Scenario.normal;
  }

  @override
  void dispose() {
    for (final c in [_name, _site, _token, _interval, _f1, _f2, _p1, _p2]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _parse(String? s) =>
      double.tryParse((s ?? '').trim().replaceAll(',', '.'));

  String? _requiredValidator(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  String? _numValidator(String? v) {
    final n = _parse(v);
    if (n == null) return 'Nombre invalide';
    if (n < 0) return 'Doit être ≥ 0';
    return null;
  }

  String? _intervalValidator(String? v) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null || n < 1) return 'Entier ≥ 1';
    return null;
  }

  Future<void> _pasteToken() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      setState(() => _token.text = text);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final d = EspDevice(
      id: widget.device?.id,
      name: _name.text.trim(),
      site: _site.text.trim(),
      token: _token.text.trim(),
      intervalSec: int.parse(_interval.text.trim()),
      baseFlow1: _parse(_f1.text)!,
      baseFlow2: _parse(_f2.text)!,
      basePressure1: _parse(_p1.text)!,
      basePressure2: _parse(_p2.text)!,
      hasPressure: _hasPressure,
      scenario: _scenario,
      useBadToken: _badToken,
    );

    if (_editing) {
      await widget.sim.updateDevice(d);
    } else {
      await widget.sim.addDevice(d);
    }
    if (mounted) Navigator.pop(context);
  }

  Widget _numField(String label, TextEditingController c,
      {String? Function(String?)? validator}) {
    return TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: validator ?? _numValidator,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Modifier l\'ESP32' : 'Nouvel ESP32'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Enregistrer')),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Identité', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              controller: _name,
              validator: _requiredValidator,
              decoration: const InputDecoration(
                labelText: 'Nom de l\'appareil',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _site,
              validator: _requiredValidator,
              decoration: const InputDecoration(
                labelText: 'Site (champ "site" du JSON)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Text('Sécurité', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              controller: _token,
              obscureText: !_showToken,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Token de cet ESP32',
                helperText: 'Envoyé dans l\'en-tête HTTP à chaque requête',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                      _showToken ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _showToken = !_showToken),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() => _token.text = generateToken()),
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Générer'),
                ),
                OutlinedButton.icon(
                  onPressed: _pasteToken,
                  icon: const Icon(Icons.paste, size: 18),
                  label: const Text('Coller'),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Envoyer un faux token'),
              subtitle: const Text(
                  'Pour vérifier que le serveur rejette bien les intrusions'),
              value: _badToken,
              onChanged: (v) => setState(() => _badToken = v),
            ),
            const SizedBox(height: 12),
            Text('Simulation', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            _numField('Intervalle d\'envoi (secondes)', _interval,
                validator: _intervalValidator),
            const SizedBox(height: 12),
            DropdownButtonFormField<Scenario>(
              value: _scenario,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Scénario',
                border: OutlineInputBorder(),
              ),
              items: Scenario.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
              onChanged: (s) => setState(() => _scenario = s ?? _scenario),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _numField('Débit 1 (L/min)', _f1)),
                const SizedBox(width: 12),
                Expanded(child: _numField('Débit 2 (L/min)', _f2)),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Capteurs de pression présents'),
              subtitle: const Text('Désactivé => pression envoyée à null'),
              value: _hasPressure,
              onChanged: (v) => setState(() => _hasPressure = v),
            ),
            if (_hasPressure)
              Row(
                children: [
                  Expanded(child: _numField('Pression 1 (bar)', _p1)),
                  const SizedBox(width: 12),
                  Expanded(child: _numField('Pression 2 (bar)', _p2)),
                ],
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(_editing ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        ),
      ),
    );
  }
}

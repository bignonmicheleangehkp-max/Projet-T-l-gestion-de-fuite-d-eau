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
  late final TextEditingController _flow;
  late final TextEditingController _pres;
  late final TextEditingController _leakProb;
  late final TextEditingController _outageProb;

  late bool _badToken;
  late bool _randomMode;
  late bool _hasPressure;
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
    _interval = TextEditingController(text: fmtInterval(d?.intervalSec ?? 10.0));
    _flow = TextEditingController(text: '${d?.baseFlow ?? 4.2}');
    _pres = TextEditingController(text: '${d?.basePressure ?? 3.1}');
    _leakProb = TextEditingController(text: '${d?.leakProbPct ?? 1.2}');
    _outageProb = TextEditingController(text: '${d?.outageProbPct ?? 0.8}');
    _badToken = d?.useBadToken ?? false;
    _randomMode = d?.randomMode ?? false;
    _hasPressure = d?.hasPressure ?? true;
  }

  @override
  void dispose() {
    for (final c in [
      _name, _site, _token, _interval, _flow, _pres, _leakProb, _outageProb,
    ]) {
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

  String? _pctValidator(String? v) {
    final n = _parse(v);
    if (n == null || n < 0 || n > 100) return 'Entre 0 et 100';
    return null;
  }

  String? _intervalValidator(String? v) {
    final n = _parse(v);
    if (n == null || n < 0.1) return 'Nombre ≥ 0,1';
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
      intervalSec: _parse(_interval.text)!,
      baseFlow: _parse(_flow.text)!,
      basePressure: _parse(_pres.text)!,
      hasPressure: _hasPressure,
      randomMode: _randomMode,
      leakProbPct: _parse(_leakProb.text)!,
      outageProbPct: _parse(_outageProb.text)!,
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
      {String? Function(String?)? validator, String? helper}) {
    return TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: validator ?? _numValidator,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? "Modifier l'ESP32" : 'Nouvel ESP32'),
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
                labelText: "Nom de l'appareil",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _site,
              validator: _requiredValidator,
              decoration: const InputDecoration(
                labelText: 'Site (champ "site" du JSON, SITE_NAME)',
                helperText: 'Les alertes sont gérées par site : même site = mêmes alertes',
                helperMaxLines: 2,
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
                labelText: 'Token de cette carte (API_TOKEN)',
                helperText: 'Envoyé dans l\'en-tête HTTP : Authorization: Token …',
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
              runSpacing: 4,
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
                  'Le serveur doit répondre 401/403 : la LED de la carte reste rouge'),
              value: _badToken,
              onChanged: (v) => setState(() => _badToken = v),
            ),
            const SizedBox(height: 12),
            Text('Simulation', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            _numField('Secondes entre deux mesures', _interval,
                validator: _intervalValidator,
                helper: 'Firmware : measureDelay = 10000 ms'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _numField('Débit amont (L/min)', _flow)),
                const SizedBox(width: 12),
                Expanded(child: _numField('Pression amont (bar)', _pres)),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Capteurs de pression présents'),
              subtitle: const Text(
                  'Désactivé => pressions à null (USE_PRESSURE_SENSORS = false) : '
                  'pas de gravité CRITIQUE possible'),
              value: _hasPressure,
              onChanged: (v) => setState(() => _hasPressure = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mode aléatoire'),
              subtitle: const Text(
                  'Fuites et coupures réseau au hasard (modifiable ensuite '
                  'depuis le panneau de contrôle)'),
              value: _randomMode,
              onChanged: (v) => setState(() => _randomMode = v),
            ),
            if (_randomMode)
              Row(
                children: [
                  Expanded(
                    child: _numField('Fuite (% par mesure)', _leakProb,
                        validator: _pctValidator,
                        helper: 'Défaut : 1,2 %'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _numField('Coupure (% par mesure)', _outageProb,
                        validator: _pctValidator,
                        helper: 'Défaut : 0,8 %'),
                  ),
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

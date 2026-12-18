import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../services/simulator.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.sim});

  final Simulator sim;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _url;
  late final TextEditingController _header;
  late final TextEditingController _prefix;
  late final TextEditingController _timeout;
  late final TextEditingController _seed;
  late final TextEditingController _flowTol;
  late final TextEditingController _presTol;

  @override
  void initState() {
    super.initState();
    final s = widget.sim.settings;
    _url = TextEditingController(text: s.baseUrl);
    _header = TextEditingController(text: s.tokenHeader);
    _prefix = TextEditingController(text: s.tokenPrefix);
    _timeout = TextEditingController(text: '${s.timeoutSec}');
    _seed = TextEditingController(text: s.seed == null ? '' : '${s.seed}');
    _flowTol = TextEditingController(text: '${s.flowTolerance}');
    _presTol = TextEditingController(text: '${s.pressureTolerance}');
  }

  @override
  void dispose() {
    for (final c in [_url, _header, _prefix, _timeout, _seed, _flowTol, _presTol]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _parse(String? s) =>
      double.tryParse((s ?? '').trim().replaceAll(',', '.'));

  String? _tolValidator(String? v) {
    final n = _parse(v);
    return (n == null || n < 0) ? 'Nombre ≥ 0' : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await widget.sim.updateSettings(AppSettings(
      baseUrl: _url.text.trim(),
      tokenHeader: _header.text.trim(),
      tokenPrefix: _prefix.text, // on garde l'espace final ("Bearer ")
      timeoutSec: int.parse(_timeout.text.trim()),
      seed: int.tryParse(_seed.text.trim()),
      flowTolerance: _parse(_flowTol.text)!,
      pressureTolerance: _parse(_presTol.text)!,
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Réglages enregistrés')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Réglages'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Enregistrer')),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _url,
              keyboardType: TextInputType.url,
              validator: (v) {
                final t = (v ?? '').trim();
                if (Uri.tryParse(t) == null ||
                    !(t.startsWith('http://') || t.startsWith('https://'))) {
                  return 'URL http(s):// complète requise';
                }
                return null;
              },
              decoration: const InputDecoration(
                labelText: "URL de l'endpoint (serverName, …/api/measurements/)",
                helperText: 'Émulateur Android : 10.0.2.2 · Linux / simulateur iOS : '
                    'localhost · téléphone réel : IP du serveur',
                helperMaxLines: 3,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _header,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Champ obligatoire'
                  : null,
              decoration: const InputDecoration(
                labelText: "Nom de l'en-tête du token",
                helperText: 'Le firmware envoie Authorization',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _prefix,
              decoration: const InputDecoration(
                labelText: 'Préfixe du token',
                helperText: 'Le firmware envoie "Token " (avec l\'espace) : Authorization: Token <API_TOKEN>',
                helperMaxLines: 3,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _timeout,
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                return (n == null || n < 1) ? 'Entier ≥ 1' : null;
              },
              decoration: const InputDecoration(
                labelText: 'Délai maximum par envoi (secondes)',
                helperText: 'Délai maximum d\'un POST',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _seed,
              keyboardType: TextInputType.number,
              validator: (v) {
                final t = (v ?? '').trim();
                return (t.isEmpty || int.tryParse(t) != null)
                    ? null
                    : 'Entier ou vide';
              },
              decoration: const InputDecoration(
                labelText: 'Graine aléatoire (optionnel)',
                helperText: 'Des simulations reproductibles',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            Text('Règles de détection',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              'À aligner sur FLOW_TOLERANCE du firmware (0,5 L/min) et sur '
              'FLOW_TOLERANCE / PRESSURE_TOLERANCE du backend. Elles servent à '
              'générer des valeurs qui déclenchent (ou non) les alertes, et à '
              'afficher le résultat attendu.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _flowTol,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: _tolValidator,
                    decoration: const InputDecoration(
                      labelText: 'Tolérance débit (L/min)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _presTol,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: _tolValidator,
                    decoration: const InputDecoration(
                      labelText: 'Tolérance pression (bar)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}

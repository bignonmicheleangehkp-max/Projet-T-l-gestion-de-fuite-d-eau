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

  @override
  void initState() {
    super.initState();
    final s = widget.sim.settings;
    _url = TextEditingController(text: s.baseUrl);
    _header = TextEditingController(text: s.tokenHeader);
    _prefix = TextEditingController(text: s.tokenPrefix);
    _timeout = TextEditingController(text: '${s.timeoutSec}');
  }

  @override
  void dispose() {
    _url.dispose();
    _header.dispose();
    _prefix.dispose();
    _timeout.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await widget.sim.updateSettings(AppSettings(
      baseUrl: _url.text.trim(),
      tokenHeader: _header.text.trim(),
      tokenPrefix: _prefix.text, // on garde l'espace final ("Bearer ")
      timeoutSec: int.parse(_timeout.text.trim()),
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
                final uri = Uri.tryParse(t);
                if (uri == null ||
                    !(t.startsWith('http://') || t.startsWith('https://'))) {
                  return 'URL http(s):// complète requise';
                }
                return null;
              },
              decoration: const InputDecoration(
                labelText: 'URL de l\'endpoint',
                helperText: 'Émulateur Android : 10.0.2.2 · simulateur iOS : '
                    'localhost · téléphone réel : IP du serveur',
                helperMaxLines: 2,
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
                labelText: 'Nom de l\'en-tête du token',
                helperText: 'Ex. X-Device-Token ou Authorization',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _prefix,
              decoration: const InputDecoration(
                labelText: 'Préfixe du token (optionnel)',
                helperText: 'Ex. "Bearer " (avec l\'espace) pour Authorization',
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
                labelText: 'Délai maximum (secondes)',
                border: OutlineInputBorder(),
              ),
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

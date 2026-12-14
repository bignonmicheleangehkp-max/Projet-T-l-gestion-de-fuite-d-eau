import '../models/app_settings.dart';
import '../models/measurement.dart';

/// Reproduction de `evaluate_measurement` (backend) et de la règle du firmware :
///   fuite    : flow_rate_1 < flow_rate_2 - FLOW_TOLERANCE
///   critique : fuite ET pressure_1 < pressure_2 - PRESSURE_TOLERANCE
///   ignorée  : un débit est null (ni création, ni résolution)
///   résolue  : plus de fuite et une alerte ouverte => résolution automatique
///   escalade : alerte ALERTE ouverte + mesure CRITIQUE => CRITIQUE
///   pas de rétrogradation, pas de doublon d'alerte.
enum Severity { alerte, critique }

extension SeverityLabel on Severity {
  String get label => this == Severity.critique ? 'CRITIQUE' : 'ALERTE';
}

enum Effect {
  notSent,
  rejected,
  ignored,
  none,
  created,
  escalated,
  unchanged,
  resolved,
}

class Verdict {
  const Verdict({
    required this.ignored,
    required this.flowLoss,
    required this.pressureDrop,
  });

  final bool ignored;
  final bool flowLoss;
  final bool pressureDrop;

  Severity? get severity {
    if (ignored || !flowLoss) return null;
    return pressureDrop ? Severity.critique : Severity.alerte;
  }
}

class ExpectedResult {
  ExpectedResult(this.effect, this.openAfter, this.text);

  final Effect effect;

  /// Alerte ouverte (côté serveur) après cette mesure.
  final Severity? openAfter;
  final String text;
}

class ServerRules {
  static Verdict evaluate(Measurement m, AppSettings s) {
    final d1 = m.flow1;
    final d2 = m.flow2;
    final p1 = m.pressure1;
    final p2 = m.pressure2;

    if (d1 == null || d2 == null) {
      return const Verdict(ignored: true, flowLoss: false, pressureDrop: false);
    }
    final flowLoss = d1 < d2 - s.flowTolerance;
    final pressureDrop =
        p1 != null && p2 != null && p1 < p2 - s.pressureTolerance;
    return Verdict(ignored: false, flowLoss: flowLoss, pressureDrop: pressureDrop);
  }

  /// Applique la règle à l'état d'alerte [open] (null = aucune alerte ouverte).
  static ExpectedResult apply(Severity? open, Verdict v) {
    if (v.ignored) {
      return ExpectedResult(Effect.ignored, open,
          'Mesure ignorée : un débit est null (ni création, ni résolution)');
    }
    final sev = v.severity;
    if (sev == null) {
      if (open != null) {
        return ExpectedResult(
            Effect.resolved, null, 'Alerte ${open.label} résolue automatiquement');
      }
      return ExpectedResult(
          Effect.none,
          null,
          v.pressureDrop
              ? 'Aucune alerte (chute de pression seule : ignorée)'
              : 'Aucune alerte (débits cohérents)');
    }
    if (open == null) {
      return ExpectedResult(
          Effect.created, sev, "Création d'une alerte ${sev.label}");
    }
    if (sev == Severity.critique && open != Severity.critique) {
      return ExpectedResult(
          Effect.escalated, Severity.critique, 'Escalade ALERTE → CRITIQUE');
    }
    return ExpectedResult(Effect.unchanged, open,
        'Alerte ${open.label} déjà ouverte : aucun changement');
  }

  static String describe(Verdict v) {
    if (v.ignored) return 'Aucune évaluation (un débit est null)';
    final sev = v.severity;
    if (sev == null) {
      return v.pressureDrop
          ? 'Pas de fuite (chute de pression seule : ignorée)'
          : 'Pas de fuite';
    }
    return 'Fuite détectée : gravité ${sev.label}';
  }
}

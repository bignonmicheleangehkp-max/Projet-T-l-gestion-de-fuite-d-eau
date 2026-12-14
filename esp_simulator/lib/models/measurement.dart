/// Mesure au format exact du firmware ESP32 (transformDataToJson) :
/// {"site":"Site_1","pressure_1":null,"pressure_2":null,"flow_rate_1":12.3,"flow_rate_2":10.1}
/// Sur la carte : capteur 1 = aval, capteur 2 = amont
/// (fuite <=> flow_rate_1 < flow_rate_2 - FLOW_TOLERANCE).
class Measurement {
  Measurement({
    required this.site,
    this.pressure1,
    this.pressure2,
    this.flow1,
    this.flow2,
  });

  final String site;
  final double? pressure1;
  final double? pressure2;
  final double? flow1;
  final double? flow2;

  /// Même ordre de clés que le firmware ; null si le capteur est absent.
  Map<String, dynamic> toJson() => {
        'site': site,
        'pressure_1': pressure1,
        'pressure_2': pressure2,
        'flow_rate_1': flow1,
        'flow_rate_2': flow2,
      };
}

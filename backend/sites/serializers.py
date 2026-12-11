from rest_framework import serializers

from .models import Site


class SiteSerializer(serializers.ModelSerializer):
    alertes_ouvertes = serializers.SerializerMethodField()
    derniere_mesure = serializers.SerializerMethodField()

    class Meta:
        model = Site
        fields = [
            "id", "nom", "localisation", "seuil_pression_min", "seuil_debit_max",
            "alertes_ouvertes", "derniere_mesure",
        ]

    def get_alertes_ouvertes(self, obj):
        return obj.alerts.exclude(statut="resolue").count()

    def get_derniere_mesure(self, obj):
        m = obj.measurements.first()
        if not m:
            return None
        return {
            "flow_rate_1": m.flow_rate_1,
            "flow_rate_2": m.flow_rate_2,
            "pressure_1": m.pressure_1,
            "pressure_2": m.pressure_2,
            "timestamp": m.timestamp,
        }

from rest_framework import serializers

from .models import Alert


class AlertSerializer(serializers.ModelSerializer):
    site_nom = serializers.CharField(source="site.nom", read_only=True)
    acquittee_par_nom = serializers.SerializerMethodField()

    class Meta:
        model = Alert
        fields = [
            "id", "site", "site_nom", "type", "gravite", "message", "statut",
            "created_at", "resolved_at", "acquittee_par", "acquittee_par_nom",
            "acquittee_le", "niveau_escalade",
        ]

    def get_acquittee_par_nom(self, obj):
        return str(obj.acquittee_par) if obj.acquittee_par else None

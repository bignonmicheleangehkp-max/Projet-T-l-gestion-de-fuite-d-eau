from rest_framework import serializers

from .models import Notification


class NotificationSerializer(serializers.ModelSerializer):
    contact_nom = serializers.SerializerMethodField()
    site_nom = serializers.CharField(source="alert.site.nom", read_only=True)
    alert_type = serializers.CharField(source="alert.type", read_only=True)

    class Meta:
        model = Notification
        fields = [
            "id", "alert", "alert_type", "site_nom", "contact", "contact_nom",
            "canal", "statut", "destinataire", "sujet", "message",
            "created_at", "sent_at", "erreur",
        ]

    def get_contact_nom(self, obj):
        return str(obj.contact)

from django.db import models

# Create your models here.

class Alert(models.Model):
    class Gravite(models.TextChoices):
        INFO = "info", "Info"
        ALERTE = "alerte", "Alerte"
        CRITIQUE = "critique", "Critique"

    class Statut(models.TextChoices):
        OUVERTE = "ouverte", "Ouverte"
        NOTIFIEE = "notifiee", "Notifiée"
        RESOLUE = "resolue", "Résolue"

    site = models.ForeignKey("sites.Site", on_delete=models.CASCADE, related_name="alerts")
    type = models.CharField(max_length=50)                      # ex : "pression_basse", "fuite"
    gravite = models.CharField(max_length=10, choices=Gravite.choices, default=Gravite.ALERTE)
    message = models.TextField()
    statut = models.CharField(max_length=10, choices=Statut.choices, default=Statut.OUVERTE)
    created_at = models.DateTimeField(auto_now_add=True)
    resolved_at = models.DateTimeField(null=True, blank=True)
    acquittee_par = models.ForeignKey(
        "notifications.Contact", null=True, blank=True,
        on_delete=models.SET_NULL, related_name="alertes_acquittees",
    )
    acquittee_le = models.DateTimeField(null=True, blank=True)
    niveau_escalade = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"[{self.gravite}] {self.site} - {self.type}"
from django.db import models
from django.utils import timezone
# Create your models here.


from django.db import models


class Contact(models.Model):
    nom = models.CharField(max_length=100)
    prenom = models.CharField(max_length=100)
    email = models.EmailField(blank=True)
    telephone = models.CharField(max_length=30, blank=True)     # format international : +229...
    whatsapp = models.CharField(max_length=30, blank=True)
    sites = models.ManyToManyField("sites.Site", related_name="contacts", blank=True)

    def __str__(self):
        return f"{self.prenom} {self.nom}"


class Notification(models.Model):
    class Canal(models.TextChoices):
        WHATSAPP = "whatsapp", "WhatsApp"
        SMS = "sms", "SMS"
        EMAIL = "email", "Email"
        APPEL = "appel", "Appel"

    class Statut(models.TextChoices):
        EN_ATTENTE = "en_attente", "En attente"
        ENVOYE = "envoye", "Envoyé"
        ECHEC = "echec", "Échec"

    alert = models.ForeignKey("decisions.Alert", on_delete=models.CASCADE, related_name="notifications")
    contact = models.ForeignKey(Contact, on_delete=models.CASCADE, related_name="notifications")
    canal = models.CharField(max_length=10, choices=Canal.choices)
    statut = models.CharField(max_length=12, choices=Statut.choices, default=Statut.EN_ATTENTE)

    
    destinataire = models.CharField(max_length=255, blank=True)   
    sujet = models.CharField(max_length=255, blank=True)
    message = models.TextField(blank=True)                       
    message_id = models.CharField(max_length=255, blank=True)     

    created_at = models.DateTimeField(default=timezone.now)
    sent_at = models.DateTimeField(null=True, blank=True)
    erreur = models.TextField(blank=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.canal} -> {self.contact} ({self.statut})"
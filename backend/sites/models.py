from django.db import models

# Create your models here.
class Site(models.Model):
    nom = models.CharField(max_length=100, unique=True)
    localisation = models.CharField(max_length=255, blank=True)
    seuil_pression_min = models.FloatField(null=True, blank=True)
    seuil_debit_max = models.FloatField(null = True, blank=True)


    def __str__(self):
        return self.nom

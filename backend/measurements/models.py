from django.db import models


class Measurement(models.Model):
    site = models.ForeignKey("sites.Site", on_delete=models.CASCADE, related_name="measurements")
    flow_rate_1 = models.FloatField(null=True, blank=True)
    flow_rate_2 = models.FloatField(null=True, blank=True)
    pressure_1 = models.FloatField(null=True, blank=True)
    pressure_2 = models.FloatField(null=True, blank=True)
    timestamp = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-timestamp"]
        indexes = [models.Index(fields=["site", "-timestamp"])]

    def __str__(self):
        return f"{self.site} @ {self.timestamp:%Y-%m-%d %H:%M:%S}"
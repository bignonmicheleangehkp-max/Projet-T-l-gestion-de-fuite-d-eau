from datetime import timedelta

from celery import shared_task
from django.conf import settings
from django.utils import timezone

from sites.models import Site
from .models import Alert

SILENT = "capteur_silencieux"


def _fmt_duration(seconds: int) -> str:
    minutes, sec = divmod(max(seconds, 0), 60)
    hours, minutes = divmod(minutes, 60)
    if hours:
        return f"{hours} h {minutes:02d} min"
    if minutes:
        return f"{minutes} min {sec:02d} s"
    return f"{sec} s"


@shared_task
def check_silent_sensors():
    timeout = timedelta(seconds=getattr(settings, "SENSOR_SILENCE_SECONDS", 60))
    notify = getattr(settings, "SENSOR_SILENCE_NOTIFY", False)
    now = timezone.now()
    opened, resolved = [], []

    for site in Site.objects.all():
        last = site.measurements.first()  # Meta.ordering = ["-timestamp"] -> la plus récente
        if last is None:
            continue  # site jamais alimenté : rien à surveiller pour l'instant

        silence = now - last.timestamp
        existing = (
            Alert.objects.filter(site=site, type=SILENT)
            .exclude(statut=Alert.Statut.RESOLUE)
            .first()
        )

        if silence > timeout:
            if existing is None:
                alert = Alert.objects.create(
                    site=site,
                    type=SILENT,
                    gravite=Alert.Gravite.CRITIQUE,
                    message=f"Aucune mesure reçue sur {site} depuis {_fmt_duration(int(silence.total_seconds()))}.",
                )
                opened.append(alert.id)
                if notify:
                    from notifications.tasks import send_alert_notifications

                    send_alert_notifications.delay(alert.id)
        elif existing is not None:
            existing.statut = Alert.Statut.RESOLUE
            existing.resolved_at = now
            existing.save(update_fields=["statut", "resolved_at"])
            resolved.append(existing.id)

    return {"ouvertes": opened, "resolues": resolved}
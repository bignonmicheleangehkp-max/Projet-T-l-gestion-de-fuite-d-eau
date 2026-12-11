from celery import shared_task

from decisions.models import Alert
from .services import notify_alert


@shared_task
def send_alert_notifications(alert_id):
    alert = Alert.objects.get(pk=alert_id)
    if alert.statut == Alert.Statut.RESOLUE:
        return
    notify_alert(alert)
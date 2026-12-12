from celery import shared_task

from decisions.models import Alert
from .services import ESCALADE, notify_alert


@shared_task
def send_alert_notifications(alert_id, niveau=0):
    alert = Alert.objects.get(pk=alert_id)

    if alert.statut == Alert.Statut.RESOLUE:
        return "resolue"
    if alert.acquittee_le is not None:
        return "acquittee"
    if alert.niveau_escalade != niveau:
        return "deja_traite"

    etapes = ESCALADE.get(alert.gravite, ESCALADE["info"])
    if niveau >= len(etapes):
        return "termine"

    delai, canaux = etapes[niveau]
    notify_alert(alert, canaux)

    alert.niveau_escalade = niveau + 1
    alert.save(update_fields=["niveau_escalade"])

    if niveau + 1 < len(etapes):
        delai_suivant = etapes[niveau + 1][0]
        send_alert_notifications.apply_async(
            (alert_id, niveau + 1),
            countdown=(delai_suivant - delai) * 60,
        )
    return f"etape_{niveau}_envoyee"
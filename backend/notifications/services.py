from django.conf import settings
from django.core.mail import send_mail
from django.utils import timezone

from decisions.models import Alert
from .models import Notification


CHANNELS_BY_GRAVITE = {
    "info": ["email"],
    "alerte": ["email"],
    "critique": ["email"],
}


def _send_email(contact, alert):
    if not contact.email:
        raise ValueError("Contact without email address")
    send_mail(
        subject=f"[{alert.gravite.upper()}] {alert.site} - {alert.type}",
        message=alert.message,
        from_email=settings.DEFAULT_FROM_EMAIL,
        recipient_list=[contact.email],
        fail_silently=False,
    )


SENDERS = {"email": _send_email}


def notify_alert(alert):
    channels = CHANNELS_BY_GRAVITE.get(alert.gravite, ["email"])

    for contact in alert.site.contacts.all():
        for canal in channels:
            notification = Notification.objects.create(
                alert=alert, contact=contact, canal=canal
            )
            try:
                sender = SENDERS.get(canal)
                if sender is None:
                    raise NotImplementedError(f"Channel '{canal}' not implemented yet")
                sender(contact, alert)
                notification.statut = Notification.Statut.ENVOYE
                notification.sent_at = timezone.now()
            except Exception as exc:
                notification.statut = Notification.Statut.ECHEC
                notification.erreur = str(exc)
            notification.save()

    if alert.statut == Alert.Statut.OUVERTE:
        alert.statut = Alert.Statut.NOTIFIEE
        alert.save(update_fields=["statut"])
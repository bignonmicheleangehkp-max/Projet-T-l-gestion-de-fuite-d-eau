from django.conf import settings
from django.core.mail import send_mail
from django.utils import timezone

from decisions.models import Alert
from .models import Notification
from .whatsapp import send_whatsapp


CHANNELS_BY_GRAVITE = {
    "info": ["email"],
    "alerte": ["email", "whatsapp"],
    "critique": ["email", "whatsapp"],
}



def _address_email(contact):
    return contact.email


def _address_whatsapp(contact):
    return contact.whatsapp or contact.telephone



def _send_email(destinataire, sujet, message):
    send_mail(
        subject=sujet,
        message=message,
        from_email=settings.DEFAULT_FROM_EMAIL,
        recipient_list=[destinataire],
        fail_silently=False,
    )
    return ""


def _send_whatsapp(destinataire, sujet, message):
    result = send_whatsapp(destinataire, message)
    return result.get("id", {}).get("_serialized", "")


CHANNELS = {
    "email": {"address": _address_email, "send": _send_email},
    "whatsapp": {"address": _address_whatsapp, "send": _send_whatsapp},
}


def build_subject(alert):
    return f"[{alert.gravite.upper()}] {alert.site} - {alert.type}"


def build_message(alert):
    return f"{build_subject(alert)}\n{alert.message}"


def notify_alert(alert):
    channels = CHANNELS_BY_GRAVITE.get(alert.gravite, ["email"])
    sujet = build_subject(alert)
    message = build_message(alert) if False else alert.message

    for contact in alert.site.contacts.all():
        for canal in channels:
            config = CHANNELS.get(canal)
            destinataire = config["address"](contact) if config else ""

            
            notification = Notification.objects.create(
                alert=alert,
                contact=contact,
                canal=canal,
                destinataire=destinataire,
                sujet=sujet,
                message=(f"{sujet}\n{alert.message}" if canal == "whatsapp" else alert.message),
            )

            
            try:
                if config is None:
                    raise NotImplementedError(f"Canal '{canal}' non implémenté")
                if not destinataire:
                    raise ValueError(f"Aucun contact {canal} renseigné")
                notification.message_id = config["send"](
                    destinataire, sujet, notification.message
                )
                notification.statut = Notification.Statut.ENVOYE
                notification.sent_at = timezone.now()
            except Exception as exc:
                notification.statut = Notification.Statut.ECHEC
                notification.erreur = str(exc)[:2000]
            notification.save()

    if alert.statut == Alert.Statut.OUVERTE:
        alert.statut = Alert.Statut.NOTIFIEE
        alert.save(update_fields=["statut"])
from django.conf import settings
from django.core.mail import send_mail
from django.utils import timezone

from decisions.models import Alert
from .models import Notification
from .sms import send_sms
from .whatsapp import send_whatsapp
from .email import send_email
from .appel import send_appel


def _address_appel(contact):
    return contact.telephone


def _send_appel(destinataire, sujet, message):
    return send_appel(destinataire).get("id", "")

ESCALADE = {
    "info":     [(0, ["email"])],
    "alerte":   [(0, ["email", "sms"])],
    "critique": [(0, ["email", "sms"]), (5, ["whatsapp"]), (10, ["appel"])],
    #"appel": {"address": _address_appel, "send": _send_appel},
}

def _address_email(contact):
    return contact.email


def _address_whatsapp(contact):
    return contact.whatsapp or contact.telephone


def _address_sms(contact):
    return contact.telephone



def _send_email(destinataire, sujet, message):
    return send_email(destinataire, sujet, message).get("messageId", "")

def _send_whatsapp(destinataire, sujet, message):
    result = send_whatsapp(destinataire, message)
    return result.get("id", {}).get("_serialized", "")


def _send_sms(destinataire, sujet, message):
    result = send_sms(destinataire, message)
    data = result.get("data", {}) or {}
    return str(data.get("smsBatchId") or data.get("_id") or "")



CHANNELS = {
    "email": {"address": _address_email, "send": _send_email},
    "whatsapp": {"address": _address_whatsapp, "send": _send_whatsapp},
    "sms": {"address": _address_sms, "send": _send_sms},
     "appel": {"address": _address_appel, "send": _send_appel},
}


def build_subject(alert):
    return f"[{alert.gravite.upper()}] {alert.site} - {alert.type}"


def notify_alert(alert, canaux):
    sujet = build_subject(alert)

    for contact in alert.site.contacts.all():
        for canal in canaux:
            config = CHANNELS.get(canal)
            destinataire = config["address"](contact) if config else ""

            
            texte = alert.message if canal == "sms" else f"{sujet}\n{alert.message}"

            
            notification = Notification.objects.create(
                alert=alert,
                contact=contact,
                canal=canal,
                destinataire=destinataire,
                sujet=sujet,
                message=texte,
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



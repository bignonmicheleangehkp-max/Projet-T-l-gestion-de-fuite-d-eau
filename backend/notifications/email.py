import requests
from django.conf import settings


class EmailError(Exception):
    pass


def send_email(to: str, sujet: str, texte: str) -> dict:
    if not settings.BREVO_API_KEY:
        raise EmailError("BREVO_API_KEY manquant")
    if not settings.EMAIL_SENDER:
        raise EmailError("EMAIL_SENDER manquant")

    resp = requests.post(
        "https://api.brevo.com/v3/smtp/email",
        json={
            "sender": {
                "name": settings.EMAIL_SENDER_NAME,
                "email": settings.EMAIL_SENDER,
            },
            "to": [{"email": to}],
            "subject": sujet,
            "textContent": texte,
        },
        headers={
            "api-key": settings.BREVO_API_KEY,
            "accept": "application/json",
            "content-type": "application/json",
        },
        timeout=15,
    )
    if resp.status_code >= 400:
        raise EmailError(f"{resp.status_code}: {resp.text}")
    return resp.json()

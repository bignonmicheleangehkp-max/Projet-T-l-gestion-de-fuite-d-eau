import requests
from django.conf import settings


class SMSError(Exception):
    pass


def send_sms(to: str, text: str) -> dict:
    """`to` : numéro international, avec ou sans '+'."""
    if not settings.TEXTBEE_API_KEY or not settings.TEXTBEE_DEVICE_ID:
        raise SMSError("TEXTBEE_API_KEY ou TEXTBEE_DEVICE_ID manquant")

    phone = "+" + to.lstrip("+")
    resp = requests.post(
        f"{settings.TEXTBEE_URL}/gateway/devices/{settings.TEXTBEE_DEVICE_ID}/send-sms",
        json={"recipients": [phone], "message": text},
        headers={"x-api-key": settings.TEXTBEE_API_KEY},
        timeout=15,
    )
    if resp.status_code >= 400:
        raise SMSError(f"{resp.status_code}: {resp.text}")
    return resp.json()
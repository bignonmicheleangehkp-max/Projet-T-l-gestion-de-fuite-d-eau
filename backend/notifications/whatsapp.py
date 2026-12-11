import requests
from django.conf import settings


class WhatsAppError(Exception):
    pass


def send_whatsapp(to: str, text: str) -> dict:
    """`to` : numéro international, avec ou sans '+'."""
    headers = {"X-Api-Key": settings.WAHA_API_KEY}
    phone = to.lstrip("+")

    check = requests.get(
        f"{settings.WAHA_URL}/api/contacts/check-exists",
        params={"phone": phone, "session": settings.WAHA_SESSION},
        headers=headers,
        timeout=15,
    )
    if check.status_code >= 400:
        raise WhatsAppError(f"check-exists {check.status_code}: {check.text}")
    data = check.json()
    if not data.get("numberExists"):
        raise WhatsAppError(f"Numéro sans compte WhatsApp : {phone}")

    resp = requests.post(
        f"{settings.WAHA_URL}/api/sendText",
        json={"chatId": data["chatId"], "text": text, "session": settings.WAHA_SESSION},
        headers=headers,
        timeout=15,
    )
    if resp.status_code >= 400:
        raise WhatsAppError(f"{resp.status_code}: {resp.text}")
    return resp.json()

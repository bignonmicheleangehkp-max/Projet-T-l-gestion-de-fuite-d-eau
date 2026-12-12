import requests
from django.conf import settings


class AppelError(Exception):
    pass


def send_appel(to: str) -> dict:
    """Demande au telephone Android de composer `to` puis de raccrocher."""
    if not settings.NTFY_TOPIC:
        raise AppelError("NTFY_TOPIC manquant")

    resp = requests.post(
        f"{settings.NTFY_URL}/{settings.NTFY_TOPIC}",
        data=("+" + to.lstrip("+")).encode("utf-8"),
        headers={"Priority": "5", "Title": "Appel alerte fuite"},
        timeout=15,
    )
    if resp.status_code >= 400:
        raise AppelError(f"{resp.status_code}: {resp.text}")
    return resp.json()

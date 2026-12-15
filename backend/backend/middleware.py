import ipaddress

from django.conf import settings

PRIVATE_NETWORKS = [
    ipaddress.ip_network("192.168.0.0/16"),
    # décommente pour d'autres réseaux privés :
    # ipaddress.ip_network("10.0.0.0/8"),
    # ipaddress.ip_network("172.16.0.0/12"),
]


class PrivateNetworkHostMiddleware:
    """Autorise les Host qui sont des IP privées, sans les lister une à une."""

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        raw = request.META.get("HTTP_HOST", "")
        host = raw.rsplit(":", 1)[0] if not raw.startswith("[") else ""
        try:
            ip = ipaddress.ip_address(host)
        except ValueError:
            ip = None

        if ip and any(ip in net for net in PRIVATE_NETWORKS):
            if host not in settings.ALLOWED_HOSTS:
                settings.ALLOWED_HOSTS.append(host)
        return self.get_response(request)
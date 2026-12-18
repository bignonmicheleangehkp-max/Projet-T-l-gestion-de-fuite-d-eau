from rest_framework import generics

from backend.api_utils import filter_by_site, parse_limit
from .models import Notification
from .serializers import NotificationSerializer


class NotificationList(generics.ListAPIView):
    """GET /api/notifications/?alert=&statut=&canal=&site=&limit="""
    serializer_class = NotificationSerializer
    pagination_class = None

    def get_queryset(self):
        p = self.request.query_params
        qs = Notification.objects.select_related("alert", "alert__site", "contact")
        if p.get("alert"):
            qs = qs.filter(alert_id=p["alert"])
        if p.get("statut"):
            qs = qs.filter(statut=p["statut"])
        if p.get("canal"):
            qs = qs.filter(canal=p["canal"])
        qs = filter_by_site(qs, p, field="alert__site")
        return qs[: parse_limit(p)]

from django.db import transaction
from django.utils.dateparse import parse_datetime
from rest_framework import generics

from backend.api_utils import filter_by_site, parse_limit
from decisions.rules import evaluate_measurement
from notifications.tasks import send_alert_notifications
from .models import Measurement
from .serializers import MeasurementSerializer


class MeasurementListCreate(generics.ListCreateAPIView):
    """
    GET  /api/measurements/?site=<nom|id>&since=<ISO8601>&limit=200
    POST /api/measurements/   (capteur)
    """
    serializer_class = MeasurementSerializer
    pagination_class = None

    def get_queryset(self):
        p = self.request.query_params
        qs = Measurement.objects.select_related("site")
        qs = filter_by_site(qs, p)
        since = parse_datetime(p["since"]) if p.get("since") else None
        if since:
            qs = qs.filter(timestamp__gte=since)
        return qs[: parse_limit(p)]

    def perform_create(self, serializer):
        measurement = serializer.save()
        alert = evaluate_measurement(measurement)
        if alert:
            transaction.on_commit(lambda: send_alert_notifications.delay(alert.id))

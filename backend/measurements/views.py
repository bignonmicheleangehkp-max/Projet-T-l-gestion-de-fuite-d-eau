from django.db import transaction
from rest_framework import generics

from decisions.rules import evaluate_measurement
from notifications.tasks import send_alert_notifications
from .models import Measurement
from .serializers import MeasurementSerializer



class MeasurementListCreate(generics.ListCreateAPIView):
    queryset = Measurement.objects.all()
    serializer_class = MeasurementSerializer

    def perform_create(self, serializer):
        measurement = serializer.save()
        alert = evaluate_measurement(measurement)
        if alert:
            transaction.on_commit(lambda: send_alert_notifications.delay(alert.id))
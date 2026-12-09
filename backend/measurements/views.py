from rest_framework import generics

from decisions.rules import evaluate_measurement
from notifications.services import notify_alert
from .models import Measurement
from .serializers import MeasurementSerializer


class MeasurementListCreate(generics.ListCreateAPIView):
    queryset = Measurement.objects.all()
    serializer_class = MeasurementSerializer

    def perform_create(self, serializer):
        measurement = serializer.save()
        alert = evaluate_measurement(measurement)
        if alert:
            notify_alert(alert)
from rest_framework import generics
from .models import Measurement
from .serializers import MeasurementSerializer


class MeasurementListCreate(generics.ListCreateAPIView):
    queryset = Measurement.objects.all()
    serializer_class = MeasurementSerializer
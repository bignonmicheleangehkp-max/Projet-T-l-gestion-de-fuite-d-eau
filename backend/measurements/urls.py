from django.urls import path
from .views import MeasurementListCreate

urlpatterns = [
    path("measurements/", MeasurementListCreate.as_view()),
]
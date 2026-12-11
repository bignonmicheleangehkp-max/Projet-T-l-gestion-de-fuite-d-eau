from django.urls import path
from .views import acquitter_alerte

urlpatterns = [
    path("alerts/<int:pk>/acquitter/", acquitter_alerte),
]

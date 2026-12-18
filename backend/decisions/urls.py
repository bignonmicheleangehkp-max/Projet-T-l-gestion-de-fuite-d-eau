from django.urls import path

from .views import AlertDetail, AlertList, acquitter_alerte, resoudre_alerte

urlpatterns = [
    path("alerts/", AlertList.as_view()),
    path("alerts/<int:pk>/", AlertDetail.as_view()),
    path("alerts/<int:pk>/acquitter/", acquitter_alerte),
    path("alerts/<int:pk>/resoudre/", resoudre_alerte),
]

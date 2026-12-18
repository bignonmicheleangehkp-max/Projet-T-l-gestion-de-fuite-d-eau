from django.contrib import admin
from django.urls import include, path

urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/", include("sites.urls")),
    path("api/", include("measurements.urls")),
    path("api/", include("decisions.urls")),
    path("api/", include("notifications.urls")),
]

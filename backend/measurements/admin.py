from django.contrib import admin
from .models import Measurement
# Register your models here.

class MeasurementAdmin(admin.ModelAdmin):
    list_display = ("site", "flow_rate_1", "flow_rate_2", "pressure_1", "pressure_2", "timestamp")
    list_filter = ("site",)
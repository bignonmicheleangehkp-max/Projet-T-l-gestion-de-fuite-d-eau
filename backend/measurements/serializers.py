from rest_framework import serializers
from sites.models import Site
from .models import Measurement


class MeasurementSerializer(serializers.ModelSerializer):
    
    site = serializers.SlugRelatedField(slug_field="nom", queryset=Site.objects.all())

    class Meta:
        model = Measurement
        fields = ["id", "site", "flow_rate_1", "flow_rate_2", "pressure_1", "pressure_2", "timestamp"]
        read_only_fields = ["id", "timestamp"]
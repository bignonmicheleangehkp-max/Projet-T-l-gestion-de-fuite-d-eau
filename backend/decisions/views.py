from django.utils import timezone
from rest_framework import generics
from rest_framework.decorators import api_view
from rest_framework.response import Response

from backend.api_utils import filter_by_site, parse_limit
from notifications.models import Contact
from .models import Alert
from .serializers import AlertSerializer


@api_view(["POST"])
def acquitter_alerte(request, pk):
    try:
        alert = Alert.objects.get(pk=pk)
    except Alert.DoesNotExist:
        return Response({"detail": "Alert not found"}, status=404)

    if alert.acquittee_le is None:
        contact_id = request.data.get("contact_id")
        contact = Contact.objects.filter(pk=contact_id).first() if contact_id else None
        alert.acquittee_le = timezone.now()
        alert.acquittee_par = contact
        alert.save(update_fields=["acquittee_le", "acquittee_par"])
    return Response({"id": alert.id, "acquittee_le": alert.acquittee_le})


@api_view(["POST"])
def resoudre_alerte(request, pk):
    try:
        alert = Alert.objects.get(pk=pk)
    except Alert.DoesNotExist:
        return Response({"detail": "Alert not found"}, status=404)

    if alert.statut != Alert.Statut.RESOLUE:
        alert.statut = Alert.Statut.RESOLUE
        alert.resolved_at = timezone.now()
        alert.save(update_fields=["statut", "resolved_at"])
    return Response(AlertSerializer(alert).data)


class AlertList(generics.ListAPIView):
    """GET /api/alerts/?statut=&gravite=&site=&non_acquittees=1&limit="""
    serializer_class = AlertSerializer
    pagination_class = None

    def get_queryset(self):
        p = self.request.query_params
        qs = Alert.objects.select_related("site", "acquittee_par")
        if p.get("statut"):
            qs = qs.filter(statut=p["statut"])
        if p.get("gravite"):
            qs = qs.filter(gravite=p["gravite"])
        if p.get("non_acquittees") in ("1", "true", "True"):
            qs = qs.filter(acquittee_le__isnull=True)
        qs = filter_by_site(qs, p)
        return qs[: parse_limit(p)]


class AlertDetail(generics.RetrieveAPIView):
    queryset = Alert.objects.select_related("site", "acquittee_par")
    serializer_class = AlertSerializer

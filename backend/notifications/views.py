from django.utils import timezone
from rest_framework.decorators import api_view
from rest_framework.response import Response

from notifications.models import Contact
from .models import Alert


@api_view(["POST"])
def acquitter_alerte(request, pk):
    try:
        alert = Alert.objects.get(pk=pk)
    except Alert.DoesNotExist:
        return Response({"detail": "Alerte introuvable"}, status=404)

    if alert.acquittee_le is None:
        contact_id = request.data.get("contact_id")
        contact = Contact.objects.filter(pk=contact_id).first() if contact_id else None
        alert.acquittee_le = timezone.now()
        alert.acquittee_par = contact
        alert.save(update_fields=["acquittee_le", "acquittee_par"])
    return Response({"id": alert.id, "acquittee_le": alert.acquittee_le})
from django.utils import timezone

from .models import Alert

FLOW_TOLERANCE = 0.5   
PRESSURE_TOLERANCE = 0.1  
LEAK = "fuite"


def evaluate_measurement(measurement):
    site = measurement.site
    d1, d2 = measurement.flow_rate_1, measurement.flow_rate_2
    p1, p2 = measurement.pressure_1, measurement.pressure_2

    if d1 is None or d2 is None:
        return None                     

    flow_loss = d1 < d2 - FLOW_TOLERANCE
    pressure_drop = (
        p1 is not None and p2 is not None and p1 < p2 - PRESSURE_TOLERANCE
    )   

    existing = (
        Alert.objects.filter(site=site, type=LEAK)
        .exclude(statut=Alert.Statut.RESOLUE)
        .first()
    )

    
    if not flow_loss:
        if existing:
            existing.statut = Alert.Statut.RESOLUE
            existing.resolved_at = timezone.now()
            existing.save(update_fields=["statut", "resolved_at"])
        return None

    gravite = Alert.Gravite.CRITIQUE if pressure_drop else Alert.Gravite.ALERTE
    message = f"Fuite suspectée sur {site} : débit 1 = {d1} L/min < débit 2 = {d2} L/min"
    if pressure_drop:
        message += f" ; pression 1 = {p1} bar < pression 2 = {p2} bar"

    
    if existing is None:
        return Alert.objects.create(site=site, type=LEAK, gravite=gravite, message=message)

   
    if gravite == Alert.Gravite.CRITIQUE and existing.gravite != Alert.Gravite.CRITIQUE:
        existing.gravite = gravite
        existing.message = message
        existing.save(update_fields=["gravite", "message"])
        return existing

    return None  
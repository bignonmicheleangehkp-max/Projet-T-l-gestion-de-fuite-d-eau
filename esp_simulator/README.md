# Simulateur ESP32 (Flutter)

Simule plusieurs cartes ESP32. Chaque carte envoie **exactement la requête du firmware** :

```
POST <serverName>            (ex. http://192.168.100.16:8080/api/measurements/)
Content-Type: application/json
Authorization: Token <API_TOKEN>      (un token par carte)

{"site":"Site_1","pressure_1":3.05,"pressure_2":3.1,"flow_rate_1":4.1,"flow_rate_2":4.2}
```

- Pressions à `null` si la carte n'a pas de capteurs (`USE_PRESSURE_SENSORS = false`).
- Valeurs arrondies à 2 décimales, une mesure toutes les 10 s par défaut (`measureDelay`).
- Comme sur la carte : capteur **1 = aval**, capteur **2 = amont** ; fuite si `flow_rate_1 < flow_rate_2 − 0,5`.

## Installation

```bash
cd esp_simulator            # projet créé avec `flutter create`
# remplacez pubspec.yaml et le dossier lib/ par ceux de cette archive
flutter pub get
flutter run -d linux        # ou -d <téléphone Android>
```

Android : permission `INTERNET` + `android:usesCleartextTraffic="true"` (HTTP).
iOS : exception HTTP (`NSAllowsArbitraryLoads`) et `NSLocalNetworkUsageDescription` dans `Info.plist`.

## Panneau de contrôle (par carte)

| Commande | Effet sur les mesures | Résultat attendu côté serveur |
|---|---|---|
| Tout normal / Réparer | valeurs saines | aucune alerte ; résout une alerte ouverte |
| Fuite légère | `flow_rate_1` < `flow_rate_2` − tolérance, pressions normales | création ALERTE (sans doublon) |
| Fuite majeure | + chute de pression | CRITIQUE (ou escalade) ; ALERTE si pas de capteurs de pression |
| Chute de pression seule | pression en chute, débits normaux | rien |
| Débit 1 / 2 absent | `flow_rate_X = null` | mesure ignorée |
| Cycle complet | 2 normaux, 3 légères, 3 majeures, 1 légère, 3 normaux | création → escalade → pas de rétrogradation → résolution |
| Valeurs manuelles… | valeurs saisies (vide = null) | verdict affiché en direct |
| Couper le réseau | WiFi perdu : envoi annulé, `lastHttpCode = -1`, mesures perdues (pas de tampon sur le firmware) | rien ne change |
| Pressions défaillantes | `pressure_1/2 = null` (comme `readPressure` → NAN) | pas de gravité CRITIQUE |
| Mode manuel / aléatoire | aléatoire : fuites (15–45 mesures, une légère peut s'aggraver) et coupures (8–25 mesures) au hasard | — |

- **Voyants de la carte** simulés comme le firmware : LED verte si `!fuite && HTTP == 201`, sinon rouge ; buzzer en cas de fuite ; écran « Etat: normal » / « !! FUITE !! ».
- **Faux token** : le serveur doit répondre 401/403 ; token vide : aucun en-tête d'authentification.
- Les alertes sont gérées **par site** : deux cartes avec le même `site` partagent les mêmes alertes.
- L'état « alerte ouverte (simulée) » est suivi localement ; le bouton ↺ le remet à zéro.
- Réglages : URL, en-tête (`Authorization`), préfixe (`Token `), délai, graine, tolérances (0,5 L/min et 0,1 bar : à aligner sur le firmware et le backend).

Les tokens sont stockés en clair (shared_preferences) : suffisant pour un simulateur.

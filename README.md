# Simulateur ESP32 (Flutter)

Simule plusieurs ESP32 (débit / pression). Chaque appareil a **son propre token**,
envoyé dans un en-tête HTTP à chaque requête, avec le même JSON que le sketch Arduino :

```json
{"site":"Site_1","pressure_1":3.52,"pressure_2":3.18,"flow_rate_1":12.07,"flow_rate_2":7.95}
```

## Installation

```bash
flutter create esp_simulator
cd esp_simulator
# Remplacez pubspec.yaml et le dossier lib/ par ceux de cette archive
flutter pub get
flutter run
```

Flutter >= 3.16 recommandé (Dart 3, ListenableBuilder).

## Configuration plateforme

**Android** — `android/app/src/main/AndroidManifest.xml`, avant `<application>` :

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

et, tant que vous testez en HTTP : `android:usesCleartextTraffic="true"` sur `<application>`.

**iOS** — `ios/Runner/Info.plist` (HTTP en test uniquement ; préférez HTTPS) :

```xml
<key>NSAppTransportSecurity</key>
<dict><key>NSAllowsArbitraryLoads</key><true/></dict>
<key>NSLocalNetworkUsageDescription</key>
<string>Connexion au serveur de mesures</string>
```

## Utilisation

1. Réglages : URL de l'endpoint, nom de l'en-tête du token (défaut `X-Device-Token`),
   préfixe éventuel (`Bearer `).
2. Ajouter un ESP32 : nom, site, **token** (saisi, collé ou généré), intervalle, valeurs de base, scénario.
3. Interrupteur de la carte : démarre/arrête l'envoi périodique de cet appareil.
4. Journal : statut de chaque envoi (401/403 = token refusé).

Tests d'intrusion : activez « Envoyer un faux token » sur un appareil, ou laissez son token vide
(aucun en-tête envoyé).

## Côté ESP32 réel

Ajoutez le token du même appareil dans `sendData()` :

```cpp
const char* DEVICE_TOKEN = "le-token-de-cet-esp32";
...
http.addHeader("Content-Type", "application/json");
http.addHeader("X-Device-Token", DEVICE_TOKEN);
```

Les tokens sont stockés en clair (shared_preferences) : suffisant pour un simulateur.

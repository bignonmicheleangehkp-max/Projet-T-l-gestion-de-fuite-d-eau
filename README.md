# Projet de Télégestion et détection de fuites d'eau 

## System Esp32 code

This code is  in **main/main.ino**.<br>
The goal is allow Esp32 read flow rate and pressure of water and send data use HTTP protocole. <br>
For the code folow 4 steps : 
- WiFi connection
- Read flow rate and pressure data
- Transform data in Json
- Send data with HTTP/HTTPS protocole

  <br>

### Step 1 : WiFi connection:
For reach WiFi connection we us the librairies WiFiManager.h,who allow of don't write your wiFi name and password in programme.
With  WiFiManager.h Esp32 creat a acces point to configure connection with him.
so the the function:

```cpp
void setupWiFi() {
  WiFi.mode(WIFI_STA);

  WiFiManager wm;

  bool res = wm.autoConnect("AutoConnectAP", "password");

  if (!res){
    Serial.println("Echec de connexion, redemarrage...");
    ESP.restart();
  }

  Serial.println("WiFi connecte !");
  Serial.print("IP Address: ");
  Serial.println(WiFi.localIP());

}
```

Here Esp32 try connect a network but fail. After fail it create acces point named *AutoConnectAP* with a password who is **password**, for allow user configure connection to network.0

### Step 2 : Read flow rate and pressure data
Now we don't have pressure sensor , so we haved read this part in taking account.

#### Pressure data 

```cpp
double readPressure(int pin){
  #if USE_PRESSURE_SENSORS
    long sum = 0;
    for (int i = 0; i < 16; i++) sum += analogRead(pin); 
    float vPin = (sum / 16.0) * 3.3 / 4095.0;
    float vSensor = vPin * DIVIDER_RATIO;
    if (vSensor < SENSOR_V_MIN - 0.2) return NAN;            
    float p = (vSensor - SENSOR_V_MIN) / (SENSOR_V_MAX - SENSOR_V_MIN) * PRESSURE_MAX_BAR;
    return p < 0 ? 0 : p;
  #else
    return NAN;                                           
  #endif
}
```
So if pressure sensor is available we read data send and return value, else function return NAN

#### Flow rate data 
We use sensor YF-S201 for read flow rate. This sensor don't measure directly flow rate. It send electrical impulses: more water is fater, more small turbin spins faster, more we have impulses per second.

`` Fast water -> turbin spin -> impulses -> ESP32 count ``

```cpp
double readFlow(volatile unsigned long &pulses, unsigned long elapsedMs){
  noInterrupts();
  unsigned long n = pulses; 
  pulses = 0;
  interrupts();
  return (n / PULSES_PER_LITER) / (elapsedMs / 60000.0);
}
```
Function <span style = "color : yellow">**readFlow**</span> use noInterrupts() for stop ESP32 count and restart pulses value after put it in n variable.
interrupts() relaunch ESP32 count.

#### Transform data in Json
We serialize data who are read by ESP32.

```cpp
void setOrNull(JsonDocument &doc, const char* key, double v) {
  if (isnan(v)) doc[key] = nullptr;
  else doc[key] = round2(v);
}
```
`setOrNull()` processing value for transform NAN in null.

```cpp
String transformDataToJson(double p1, double p2, double fr1, double fr2){
  DynamicJsonDocument jsonToSend(1024);
  setOrNull(jsonToSend, "pressure_1", p1);
  setOrNull(jsonToSend, "pressure_2", p2);
  setOrNull(jsonToSend, "flow_rate_1", fr1);
  setOrNull(jsonToSend, "flow_rate_2", fr2);

  String jsonToSendStr;
  serializeJson(jsonToSend, jsonToSendStr);
  return jsonToSendStr;
}
```
`transformDataToJson()` take all value , create json array don't execed 1024 bytes.0

```json
{"pressure_1" : p1, "pressure_2": p2, "flow_rate_1" : fr1, "flow_rate_2" : fr2}
```


#### Send data with HTTP/HTTPS protocole

HTTP/HTTPS protocole is use for send data.

```cpp
void sendData(const String& jsonToSendStr, const char* url){
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("WiFi non connecte, envoi annule");
    return;
  }

  HTTPClient http;
  WiFiClientSecure secureClient;
  WiFiClient plainClient;

  bool isHttps = String(url).startsWith("https://");

  if (isHttps) {
    if (rootCACert != nullptr) {
      secureClient.setCACert(rootCACert);   
    } else {
      secureClient.setInsecure();           
    }
    http.begin(secureClient, url);
  } else {
    http.begin(plainClient, url);
  }

  http.addHeader("Content-Type", "application/json");
  int httpResponseCode = http.POST(jsonToSendStr);
  Serial.println("\nHTTP response code: " + String(httpResponseCode));
  http.end();
}

```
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
# React + Vite

This template provides a minimal setup to get React working in Vite with HMR and some ESLint rules.

Currently, two official plugins are available:

- [@vitejs/plugin-react](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react) uses [Oxc](https://oxc.rs)
- [@vitejs/plugin-react-swc](https://github.com/vitejs/vite-plugin-react/blob/main/packages/plugin-react-swc) uses [SWC](https://swc.rs/)

## React Compiler

The React Compiler is not enabled on this template because of its impact on dev & build performances. To add it, see [this documentation](https://react.dev/learn/react-compiler/installation).

## Expanding the ESLint configuration

If you are developing a production application, we recommend using TypeScript with type-aware lint rules enabled. Check out the [TS template](https://github.com/vitejs/vite/tree/main/packages/create-vite/template-react-ts) for information on how to integrate TypeScript and [`typescript-eslint`](https://typescript-eslint.io) in your project.

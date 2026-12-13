#include <WiFi.h>
#include <Wire.h>
#include <ArduinoJson.h>
#include <HTTPClient.h>
#include <WiFiManager.h>
#include <WiFiClientSecure.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <math.h>


// ----- Serveur -----
const char* serverName = "http://192.168.100.16:8080/api/measurements/";
const char* rootCACert = nullptr;
const char* SITE_NAME  = "Site_1";
const char* API_TOKEN  = "4e59aa5f316a9238a7e76b7e0241e85b118de73c";

unsigned long measureDelay = 10000;

// ----- Debitmetres -----
const int   FLOW1_PIN = 34;
const int   FLOW2_PIN = 32;
const float PULSES_PER_LITER = 450.0;
const float FLOW_TOLERANCE = 0.5;    // meme valeur que le backend (L/min)

// ----- Capteurs de pression -----
#define USE_PRESSURE_SENSORS false
const int   PRESSURE1_PIN = 35;
const int   PRESSURE2_PIN = 33;
const float PRESSURE_MAX_BAR = 10.0;
const float SENSOR_V_MIN = 0.5;
const float SENSOR_V_MAX = 4.5;
const float DIVIDER_RATIO = 1.5;

// ----- LED et buzzer -----
const int LED_GREEN_PIN = 25;
const int LED_RED_PIN   = 26;
const int BUZZER_PIN    = 27;

// ----- Ecran OLED -----
#define SCREEN_WIDTH  128
#define SCREEN_HEIGHT 64
#define OLED_ADDRESS  0x3C
#define OLED_SDA      21
#define OLED_SCL      22


Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, -1);
bool displayOk = false;
int  lastHttpCode = 0;
bool leak = false;

volatile unsigned long pulses1 = 0;
volatile unsigned long pulses2 = 0;
void IRAM_ATTR onPulse1() { pulses1++; }
void IRAM_ATTR onPulse2() { pulses2++; }

double pressure1, pressure2, flow_rate1, flow_rate2;
unsigned long lastTimeRan = 0;

double round2(double value) {
  return round(value * 100.0) / 100.0;
}


// ---------- Ecran ----------
bool oledPresent() {
  Wire.beginTransmission(OLED_ADDRESS);
  return Wire.endTransmission() == 0;
}

bool initDisplay() {
  if (!oledPresent()) return false;
  if (!display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDRESS)) return false;
  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);
  display.setTextSize(1);
  display.display();
  return true;
}

void setupDisplay() {
  Wire.begin(OLED_SDA, OLED_SCL);
  displayOk = initDisplay();
  if (displayOk) Serial.println("OLED detecte");
  else Serial.println("OLED non detecte : le programme continue sans ecran");
}

void showMessage(const char* l1, const char* l2, const char* l3) {
  if (!displayOk || !oledPresent()) return;
  display.clearDisplay();
  display.setCursor(0, 0);
  display.println(l1);
  display.println(l2);
  display.println(l3);
  display.display();
}

void printValue(const char* label, double v, const char* unit) {
  display.print(label);
  if (isnan(v)) display.print("--");
  else display.print(v, 2);
  display.print(" ");
  display.println(unit);
}

void updateDisplay() {
  if (!oledPresent()) {
    if (displayOk) Serial.println("OLED deconnecte");
    displayOk = false;
    return;
  }

  if (!displayOk) {
    displayOk = initDisplay();
    if (!displayOk) return;
    Serial.println("OLED reconnecte");
  }

  display.clearDisplay();
  display.setCursor(0, 0);
  printValue("Debit1: ", flow_rate1, "L/min");
  printValue("Debit2: ", flow_rate2, "L/min");
  printValue("Press1: ", pressure1, "bar");
  printValue("Press2: ", pressure2, "bar");
  display.println(leak ? "!! FUITE !!" : "Etat: normal");
  display.print("WiFi:");
  display.print(WiFi.status() == WL_CONNECTED ? "OK" : "KO");
  display.print(" HTTP:");
  display.println(lastHttpCode);
  display.display();
}


// ---------- LED et buzzer ----------
void updateIndicators() {
  leak = flow_rate1 < flow_rate2 - FLOW_TOLERANCE;
  bool ok = !leak && lastHttpCode == 201;

  digitalWrite(LED_GREEN_PIN, ok ? HIGH : LOW);
  digitalWrite(LED_RED_PIN,   ok ? LOW : HIGH);
}

// Bip intermittent (500 ms) tant qu'il y a une fuite, sans delay()
void updateBuzzer() {
  digitalWrite(BUZZER_PIN, leak && (millis() / 500) % 2);
}


// ---------- WiFi ----------
void configModeCallback(WiFiManager* wm) {
  showMessage("Config WiFi", "Connecte-toi a:", "AutoConnectAP");
  if (displayOk && oledPresent()) {
    display.println("puis ouvre");
    display.println("192.168.4.1");
    display.display();
  }
}

void setupWiFi() {
  WiFi.mode(WIFI_STA);

  WiFiManager wm;
  wm.setAPCallback(configModeCallback);

  bool res = wm.autoConnect("AutoConnectAP", "password");
  if (!res) {
    Serial.println("Echec de connexion, redemarrage...");
    showMessage("Echec WiFi", "Redemarrage...", "");
    delay(2000);
    ESP.restart();
  }

  Serial.println("WiFi connecte !");
  Serial.print("IP Address: ");
  Serial.println(WiFi.localIP());
  showMessage("WiFi connecte", WiFi.localIP().toString().c_str(), "");
}


// ---------- Mesures ----------
double readFlow(volatile unsigned long &pulses, unsigned long elapsedMs) {
  noInterrupts();
  unsigned long n = pulses;
  pulses = 0;
  interrupts();
  return (n / PULSES_PER_LITER) / (elapsedMs / 60000.0);
}

double readPressure(int pin) {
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


// ---------- Envoi ----------
void setOrNull(JsonDocument &doc, const char* key, double v) {
  if (isnan(v)) doc[key] = nullptr;
  else doc[key] = round2(v);
}

String transformDataToJson(double p1, double p2, double fr1, double fr2) {
  DynamicJsonDocument jsonToSend(1024);
  jsonToSend["site"] = SITE_NAME;
  setOrNull(jsonToSend, "pressure_1", p1);
  setOrNull(jsonToSend, "pressure_2", p2);
  setOrNull(jsonToSend, "flow_rate_1", fr1);
  setOrNull(jsonToSend, "flow_rate_2", fr2);

  String jsonToSendStr;
  serializeJson(jsonToSend, jsonToSendStr);
  return jsonToSendStr;
}

void sendData(const String& jsonToSendStr, const char* url) {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("WiFi non connecte, envoi annule");
    lastHttpCode = -1;
    return;
  }

  HTTPClient http;
  WiFiClientSecure secureClient;
  WiFiClient plainClient;

  bool isHttps = String(url).startsWith("https://");
  if (isHttps) {
    if (rootCACert != nullptr) secureClient.setCACert(rootCACert);
    else secureClient.setInsecure();
    http.begin(secureClient, url);
  } else {
    http.begin(plainClient, url);
  }

  http.addHeader("Content-Type", "application/json");
  http.addHeader("Authorization", String("Token ") + API_TOKEN);
  int httpResponseCode = http.POST(jsonToSendStr);
  lastHttpCode = httpResponseCode;
  Serial.println("HTTP response code: " + String(httpResponseCode));
  http.end();
}


// ---------- Programme principal ----------
void setup() {
  Serial.begin(115200);
  delay(1500);

  pinMode(LED_GREEN_PIN, OUTPUT);
  pinMode(LED_RED_PIN, OUTPUT);
  pinMode(BUZZER_PIN, OUTPUT);

  setupDisplay();
  showMessage("Demarrage...", "", "");

  // INPUT : le pont diviseur de la carte fixe deja la tension
  pinMode(FLOW1_PIN, INPUT);
  pinMode(FLOW2_PIN, INPUT);
  attachInterrupt(digitalPinToInterrupt(FLOW1_PIN), onPulse1, FALLING);
  attachInterrupt(digitalPinToInterrupt(FLOW2_PIN), onPulse2, FALLING);

  setupWiFi();

  pulses1 = 0;
  pulses2 = 0;
  lastTimeRan = millis();
}

void loop() {
  unsigned long now = millis();
  unsigned long elapsed = now - lastTimeRan;

  if (elapsed >= measureDelay) {
    lastTimeRan = now;

    flow_rate1 = readFlow(pulses1, elapsed);
    flow_rate2 = readFlow(pulses2, elapsed);
    pressure1 = readPressure(PRESSURE1_PIN);
    pressure2 = readPressure(PRESSURE2_PIN);

    String json = transformDataToJson(pressure1, pressure2, flow_rate1, flow_rate2);
    Serial.println(json);
    sendData(json, serverName);
    updateIndicators();
    updateDisplay();
  }

  updateBuzzer();
}
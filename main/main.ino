#include <WiFi.h>
#include <ArduinoJson.h>
#include <HTTPClient.h>
#include <WiFiManager.h>
#include <WiFiClientSecure.h>
#include <math.h>


//Your Domain name with URL path or IP address with path
const char* serverName = "DOMAIN_NAME_URL";
const char* rootCACert = nullptr;

unsigned long measureDelay = 10000;

// Sensor YF-S201
const int   FLOW1_PIN = 25;
const int   FLOW2_PIN = 26;
const float PULSES_PER_LITER = 450.0;

// Pressure sensor 
#define USE_PRESSURE_SENSORS false
const int   PRESSURE1_PIN = 34;
const int   PRESSURE2_PIN = 35;
const float PRESSURE_MAX_BAR = 10.0;
const float SENSOR_V_MIN = 0.5;
const float SENSOR_V_MAX = 4.5;
const float DIVIDER_RATIO = 1.5;


volatile unsigned long pulses1 = 0;
volatile unsigned long pulses2 = 0;
void IRAM_ATTR onPulse1(){ pulses1++; }
void IRAM_ATTR onPulse2(){ pulses2++; }



double pressure1, pressure2, flow_rate1, flow_rate2;
unsigned long lastTimeRan = 0;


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

double round2(double value) {
  return round(value * 100.0) / 100.0;
}

double readFlow(volatile unsigned long &pulses, unsigned long elapsedMs){
  noInterrupts();
  unsigned long n = pulses; 
  pulses = 0;
  interrupts();
  return (n / PULSES_PER_LITER) / (elapsedMs / 60000.0);
}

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

void setOrNull(JsonDocument &doc, const char* key, double v) {
  if (isnan(v)) doc[key] = nullptr;
  else doc[key] = round2(v);
}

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



void setup() {
    Serial.begin(115200);
    delay(1500);

    pinMode(FLOW1_PIN, INPUT_PULLUP);
    pinMode(FLOW2_PIN, INPUT_PULLUP);
    attachInterrupt(digitalPinToInterrupt(FLOW1_PIN), onPulse1, FALLING);
    attachInterrupt(digitalPinToInterrupt(FLOW2_PIN), onPulse2, FALLING);

  setupWiFi();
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
  }
}
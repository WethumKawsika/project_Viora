/*
 * ============================================================
 *  SmartCane ESP32 Firmware — Supabase Integration
 *  
 *  Components:
 *  - 3x HC-SR04 Ultrasonic (Front/Left/Right)
 *  - MPU6050 (Step Counter + Fall Detection)
 *  - NEO-6M GPS
 *  - Vibration Motors (x2)
 *  - Buzzer
 *  - SOS Button
 *  - Battery Monitor (ADC)
 *  - ESP32-CAM (separate, via Serial)
 * ============================================================
 */

#include <Arduino.h>
#include <WiFi.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include <Wire.h>
#include <MPU6050.h>
#include <TinyGPS++.h>
#include <HardwareSerial.h>

// ─── WiFi ─────────────────────────────────────────────────────────────────
const char* WIFI_SSID     = "YOUR_WIFI_SSID";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";

// ─── Supabase ─────────────────────────────────────────────────────────────
const char* SUPABASE_URL    = "https://YOUR_PROJECT.supabase.co";
const char* SUPABASE_KEY    = "YOUR_ANON_KEY";
const char* USER_ID         = "YOUR_USER_UUID";

// ─── Pins ─────────────────────────────────────────────────────────────────
// Ultrasonics
#define FRONT_TRIG  5
#define FRONT_ECHO  18
#define LEFT_TRIG   19
#define LEFT_ECHO   21
#define RIGHT_TRIG  22
#define RIGHT_ECHO  23

// Outputs
#define VIBRATION_1 25
#define VIBRATION_2 26
#define BUZZER_PIN  27

// Input
#define SOS_BUTTON  32
#define BATTERY_ADC 34  // ADC pin for battery voltage

// GPS Serial
#define GPS_RX_PIN  16
#define GPS_TX_PIN  17

// ─── Constants ────────────────────────────────────────────────────────────
#define OBSTACLE_THRESHOLD   50.0   // cm
#define FALL_THRESHOLD       2.5    // g force
#define STEP_THRESHOLD       1.2    // g
#define BATTERY_MAX_V        4.2
#define BATTERY_MIN_V        3.0
#define UPDATE_INTERVAL      3000   // ms
#define GPS_INTERVAL         10000  // ms

// ─── Objects ──────────────────────────────────────────────────────────────
MPU6050 mpu;
TinyGPSPlus gps;
HardwareSerial gpsSerial(1);

// ─── State ────────────────────────────────────────────────────────────────
struct CaneState {
  float frontDist = 999;
  float leftDist  = 999;
  float rightDist = 999;
  bool  frontObstacle = false;
  bool  leftObstacle  = false;
  bool  rightObstacle = false;
  double latitude   = 0;
  double longitude  = 0;
  int    steps      = 0;
  int    battery    = 0;
  bool   sos        = false;
  bool   fall       = false;
  String detectedObject = "";
};

CaneState state;
unsigned long lastUpdate  = 0;
unsigned long lastGPS     = 0;
unsigned long fallTime    = 0;
bool fallPending = false;
int stepCount    = 0;
float lastAccelMag = 1.0;

// ─── SETUP ────────────────────────────────────────────────────────────────
void setup() {
  Serial.begin(115200);
  
  // Pins
  pinMode(FRONT_TRIG, OUTPUT); pinMode(FRONT_ECHO, INPUT);
  pinMode(LEFT_TRIG,  OUTPUT); pinMode(LEFT_ECHO,  INPUT);
  pinMode(RIGHT_TRIG, OUTPUT); pinMode(RIGHT_ECHO, INPUT);
  pinMode(VIBRATION_1, OUTPUT);
  pinMode(VIBRATION_2, OUTPUT);
  pinMode(BUZZER_PIN, OUTPUT);
  pinMode(SOS_BUTTON, INPUT_PULLUP);

  // GPS
  gpsSerial.begin(9600, SERIAL_8N1, GPS_RX_PIN, GPS_TX_PIN);

  // MPU6050
  Wire.begin();
  mpu.initialize();
  if (!mpu.testConnection()) {
    Serial.println("MPU6050 connection failed!");
  }

  // WiFi
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  Serial.print("Connecting to WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\nWiFi connected: " + WiFi.localIP().toString());

  // Mark device online
  sendOnlineStatus(true);
  Serial.println("SmartCane Ready!");
}

// ─── LOOP ─────────────────────────────────────────────────────────────────
void loop() {
  // Read GPS
  while (gpsSerial.available()) {
    gps.encode(gpsSerial.read());
  }

  // Ultrasonic readings
  state.frontDist = readUltrasonic(FRONT_TRIG, FRONT_ECHO);
  state.leftDist  = readUltrasonic(LEFT_TRIG,  LEFT_ECHO);
  state.rightDist = readUltrasonic(RIGHT_TRIG, RIGHT_ECHO);

  state.frontObstacle = state.frontDist < OBSTACLE_THRESHOLD;
  state.leftObstacle  = state.leftDist  < OBSTACLE_THRESHOLD;
  state.rightObstacle = state.rightDist < OBSTACLE_THRESHOLD;

  // Handle obstacles
  if (state.frontObstacle || state.leftObstacle || state.rightObstacle) {
    triggerAlert(state.frontDist);
  } else {
    stopAlert();
  }

  // MPU6050 — Steps + Fall
  readMPU();

  // SOS Button
  if (digitalRead(SOS_BUTTON) == LOW) {
    state.sos = true;
    sendSOS();
    delay(3000); // debounce
  }

  // Fall auto-SOS after 10 seconds
  if (fallPending && millis() - fallTime > 10000) {
    fallPending = false;
    state.sos = true;
    sendSOS();
  }

  // GPS update
  if (millis() - lastGPS > GPS_INTERVAL) {
    if (gps.location.isValid()) {
      state.latitude  = gps.location.lat();
      state.longitude = gps.location.lng();
    }
    lastGPS = millis();
  }

  // Battery
  state.battery = readBattery();

  // Send to Supabase
  if (millis() - lastUpdate > UPDATE_INTERVAL) {
    sendDataToSupabase();
    lastUpdate = millis();
  }

  delay(100);
}

// ─── ULTRASONIC ───────────────────────────────────────────────────────────
float readUltrasonic(int trigPin, int echoPin) {
  digitalWrite(trigPin, LOW);
  delayMicroseconds(2);
  digitalWrite(trigPin, HIGH);
  delayMicroseconds(10);
  digitalWrite(trigPin, LOW);

  long duration = pulseIn(echoPin, HIGH, 30000);
  float distance = duration * 0.034 / 2.0;
  return (distance == 0) ? 999 : distance;
}

void triggerAlert(float dist) {
  int intensity = map((int)dist, 0, 50, 255, 50);
  analogWrite(VIBRATION_1, intensity);
  analogWrite(VIBRATION_2, intensity);

  // Beep
  if (dist < 20) {
    tone(BUZZER_PIN, 1000, 100);
  }
}

void stopAlert() {
  analogWrite(VIBRATION_1, 0);
  analogWrite(VIBRATION_2, 0);
  noTone(BUZZER_PIN);
}

// ─── MPU6050 ──────────────────────────────────────────────────────────────
void readMPU() {
  int16_t ax, ay, az, gx, gy, gz;
  mpu.getMotion6(&ax, &ay, &az, &gx, &gy, &gz);

  float accelX = ax / 16384.0;
  float accelY = ay / 16384.0;
  float accelZ = az / 16384.0;
  float accelMag = sqrt(accelX*accelX + accelY*accelY + accelZ*accelZ);

  // Step detection (zero-crossing)
  if (accelMag > STEP_THRESHOLD && lastAccelMag <= STEP_THRESHOLD) {
    stepCount++;
    state.steps = stepCount;
  }
  lastAccelMag = accelMag;

  // Fall detection
  if (accelMag > FALL_THRESHOLD) {
    state.fall = true;
    fallPending = true;
    fallTime = millis();
    sendFallAlert();
  }
}

// ─── BATTERY ──────────────────────────────────────────────────────────────
int readBattery() {
  int adcRaw = analogRead(BATTERY_ADC);
  float voltage = (adcRaw / 4095.0) * 3.3 * 2; // voltage divider
  int pct = (int)((voltage - BATTERY_MIN_V) / (BATTERY_MAX_V - BATTERY_MIN_V) * 100);
  return constrain(pct, 0, 100);
}

// ─── SUPABASE REST ────────────────────────────────────────────────────────
void sendDataToSupabase() {
  if (WiFi.status() != WL_CONNECTED) return;

  StaticJsonDocument<512> doc;
  doc["user_id"]        = USER_ID;
  doc["latitude"]       = state.latitude;
  doc["longitude"]      = state.longitude;
  doc["steps"]          = state.steps;
  doc["battery"]        = state.battery;
  doc["sos"]            = state.sos;
  doc["fall"]           = state.fall;
  doc["detected_object"] = state.detectedObject;
  doc["front_obstacle"] = state.frontObstacle;
  doc["left_obstacle"]  = state.leftObstacle;
  doc["right_obstacle"] = state.rightObstacle;
  doc["front_distance"] = state.frontDist;
  doc["left_distance"]  = state.leftDist;
  doc["right_distance"] = state.rightDist;
  doc["is_online"]      = true;

  String body;
  serializeJson(doc, body);

  HTTPClient http;
  String url = String(SUPABASE_URL) + "/rest/v1/cane_data";
  http.begin(url);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("apikey", SUPABASE_KEY);
  http.addHeader("Authorization", "Bearer " + String(SUPABASE_KEY));
  http.addHeader("Prefer", "resolution=merge-duplicates");

  int code = http.sendRequest("POST", body);
  Serial.println("Supabase upsert: " + String(code));
  http.end();

  // Reset one-time flags
  state.sos  = false;
  state.fall = false;
}

void sendSOS() {
  if (WiFi.status() != WL_CONNECTED) return;

  StaticJsonDocument<256> doc;
  doc["user_id"]   = USER_ID;
  doc["type"]      = "sos";
  doc["title"]     = "SOS Emergency";
  doc["message"]   = "Emergency button pressed! User needs help.";
  doc["latitude"]  = state.latitude;
  doc["longitude"] = state.longitude;
  doc["severity"]  = "critical";
  doc["is_read"]   = false;

  String body;
  serializeJson(doc, body);

  HTTPClient http;
  http.begin(String(SUPABASE_URL) + "/rest/v1/alerts");
  http.addHeader("Content-Type", "application/json");
  http.addHeader("apikey", SUPABASE_KEY);
  http.addHeader("Authorization", "Bearer " + String(SUPABASE_KEY));
  http.POST(body);
  http.end();

  // Long vibration SOS signal
  for (int i = 0; i < 3; i++) {
    digitalWrite(VIBRATION_1, HIGH);
    tone(BUZZER_PIN, 800, 500);
    delay(600);
    digitalWrite(VIBRATION_1, LOW);
    delay(200);
  }
}

void sendFallAlert() {
  if (WiFi.status() != WL_CONNECTED) return;

  StaticJsonDocument<256> doc;
  doc["user_id"]  = USER_ID;
  doc["type"]     = "fall";
  doc["title"]    = "Fall Detected";
  doc["message"]  = "A fall was detected. Auto SOS in 10 seconds if no response.";
  doc["severity"] = "critical";
  doc["is_read"]  = false;

  String body;
  serializeJson(doc, body);

  HTTPClient http;
  http.begin(String(SUPABASE_URL) + "/rest/v1/alerts");
  http.addHeader("Content-Type", "application/json");
  http.addHeader("apikey", SUPABASE_KEY);
  http.addHeader("Authorization", "Bearer " + String(SUPABASE_KEY));
  http.POST(body);
  http.end();
}

void sendOnlineStatus(bool online) {
  if (WiFi.status() != WL_CONNECTED) return;

  StaticJsonDocument<128> doc;
  doc["user_id"]   = USER_ID;
  doc["is_online"] = online;

  String body;
  serializeJson(doc, body);

  HTTPClient http;
  http.begin(String(SUPABASE_URL) + "/rest/v1/cane_data");
  http.addHeader("Content-Type", "application/json");
  http.addHeader("apikey", SUPABASE_KEY);
  http.addHeader("Authorization", "Bearer " + String(SUPABASE_KEY));
  http.addHeader("Prefer", "resolution=merge-duplicates");
  http.sendRequest("POST", body);
  http.end();
}

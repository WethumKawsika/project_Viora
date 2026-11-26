/*
 * ============================================================
 *  SmartCane ESP32-CAM — AI Object Detection
 *  
 *  Uses Edge Impulse or TensorFlow Lite model
 *  Detects: Person, Car, Bus, Dog, Door, Stairs
 *  Sends result to Supabase + Main ESP32 via Serial
 * ============================================================
 */

#include <Arduino.h>
#include <WiFi.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include "esp_camera.h"

// Camera model: AI-Thinker
#define PWDN_GPIO_NUM  32
#define RESET_GPIO_NUM -1
#define XCLK_GPIO_NUM  0
#define SIOD_GPIO_NUM  26
#define SIOC_GPIO_NUM  27
#define Y9_GPIO_NUM    35
#define Y8_GPIO_NUM    34
#define Y7_GPIO_NUM    39
#define Y6_GPIO_NUM    36
#define Y5_GPIO_NUM    21
#define Y4_GPIO_NUM    19
#define Y3_GPIO_NUM    18
#define Y2_GPIO_NUM    5
#define VSYNC_GPIO_NUM 25
#define HREF_GPIO_NUM  23
#define PCLK_GPIO_NUM  22

const char* WIFI_SSID     = "YOUR_WIFI_SSID";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";
const char* SUPABASE_URL  = "https://YOUR_PROJECT.supabase.co";
const char* SUPABASE_KEY  = "YOUR_ANON_KEY";
const char* USER_ID       = "YOUR_USER_UUID";

// Detected objects list
const char* OBJECTS[]   = {"Person", "Car", "Bus", "Dog", "Door", "Stairs", ""};
const char* VOICE_MSG[] = {
  "Person ahead",
  "Vehicle detected, be careful",
  "Bus approaching",
  "Dog nearby",
  "Door ahead",
  "Stairs ahead",
  ""
};

unsigned long lastDetection = 0;
#define DETECTION_INTERVAL 2000

void setup() {
  Serial.begin(115200);

  // Camera config
  camera_config_t config;
  config.ledc_channel = LEDC_CHANNEL_0;
  config.ledc_timer   = LEDC_TIMER_0;
  config.pin_d0       = Y2_GPIO_NUM;
  config.pin_d1       = Y3_GPIO_NUM;
  config.pin_d2       = Y4_GPIO_NUM;
  config.pin_d3       = Y5_GPIO_NUM;
  config.pin_d4       = Y6_GPIO_NUM;
  config.pin_d5       = Y7_GPIO_NUM;
  config.pin_d6       = Y8_GPIO_NUM;
  config.pin_d7       = Y9_GPIO_NUM;
  config.pin_xclk     = XCLK_GPIO_NUM;
  config.pin_pclk     = PCLK_GPIO_NUM;
  config.pin_vsync    = VSYNC_GPIO_NUM;
  config.pin_href     = HREF_GPIO_NUM;
  config.pin_sscb_sda = SIOD_GPIO_NUM;
  config.pin_sscb_scl = SIOC_GPIO_NUM;
  config.pin_pwdn     = PWDN_GPIO_NUM;
  config.pin_reset    = RESET_GPIO_NUM;
  config.xclk_freq_hz = 20000000;
  config.pixel_format = PIXFORMAT_JPEG;
  config.frame_size   = FRAMESIZE_QVGA; // 320x240 for inference
  config.jpeg_quality = 12;
  config.fb_count     = 1;

  esp_err_t err = esp_camera_init(&config);
  if (err != ESP_OK) {
    Serial.println("Camera init failed");
    return;
  }

  // WiFi
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
  }
  Serial.println("CAM WiFi Connected");
}

void loop() {
  if (millis() - lastDetection > DETECTION_INTERVAL) {
    String detected = runInference();
    if (detected.length() > 0) {
      sendDetectionToSupabase(detected);
      // Send to main ESP32 via Serial2
      Serial.println("DETECT:" + detected);
    }
    lastDetection = millis();
  }
  delay(100);
}

// In production: integrate Edge Impulse SDK or TFLite model
// For now, simulates detection cycle
String runInference() {
  camera_fb_t* fb = esp_camera_fb_get();
  if (!fb) return "";

  // TODO: Run your TFLite/Edge Impulse model on fb->buf
  // Example placeholder — replace with actual inference:
  // ei_impulse_result_t result;
  // run_classifier(&signal, &result, false);
  // Return highest confidence label above threshold

  // Simulation for testing:
  static int cycle = 0;
  String result = "";
  if (cycle % 10 == 0) { result = OBJECTS[cycle % 6]; }
  cycle++;

  esp_camera_fb_return(fb);
  return result;
}

void sendDetectionToSupabase(String object) {
  if (WiFi.status() != WL_CONNECTED) return;

  // 1. Update cane_data detected_object
  StaticJsonDocument<128> doc;
  doc["user_id"]         = USER_ID;
  doc["detected_object"] = object;

  String body;
  serializeJson(doc, body);

  HTTPClient http;
  http.begin(String(SUPABASE_URL) + "/rest/v1/cane_data?user_id=eq." + USER_ID);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("apikey", SUPABASE_KEY);
  http.addHeader("Authorization", "Bearer " + String(SUPABASE_KEY));
  http.PATCH(body);
  http.end();

  // 2. Insert into detection_log
  StaticJsonDocument<128> logDoc;
  logDoc["user_id"]     = USER_ID;
  logDoc["object_type"] = object;
  logDoc["confidence"]  = 0.92;

  String logBody;
  serializeJson(logDoc, logBody);

  HTTPClient http2;
  http2.begin(String(SUPABASE_URL) + "/rest/v1/detection_log");
  http2.addHeader("Content-Type", "application/json");
  http2.addHeader("apikey", SUPABASE_KEY);
  http2.addHeader("Authorization", "Bearer " + String(SUPABASE_KEY));
  http2.POST(logBody);
  http2.end();

  Serial.println("Detected & sent: " + object);
}

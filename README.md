# 🦯 SmartCane — Intelligent Mobility Assistant

A complete Flutter + Supabase mobile app with ESP32 hardware integration for assisting visually impaired users.

---

## 📱 App Features

| Feature | Description |
|--------|-------------|
| 🟢 Live Dashboard | Real-time sensor data via Supabase Realtime |
| 🗺️ Live Tracking | GPS map with path trail (flutter_map) |
| 🚨 Alerts | SOS, Fall, Battery, AI Object alerts |
| 📊 History | Weekly step chart, location log, emergencies |
| ⚙️ Settings | Profile, notifications, emergency contacts |
| 🔐 Auth | Supabase Auth (email/password) |
| 📴 Blind Mode | Large UI with giant SOS button |

---

## 🗂️ Project Structure

```
smart_cane_app/
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── theme/         app_theme.dart
│   │   ├── router/        app_router.dart
│   │   ├── models/        cane_data_model.dart, alert_model.dart
│   │   ├── services/      supabase_service.dart
│   │   └── widgets/       common_widgets.dart
│   └── features/
│       ├── splash/        splash_screen.dart
│       ├── auth/          login_screen.dart
│       ├── dashboard/     caregiver_dashboard.dart, blind_dashboard.dart
│       ├── tracking/      live_tracking_screen.dart
│       ├── alerts/        alerts_screen.dart
│       ├── history/       history_screen.dart
│       └── settings/      settings_screen.dart
├── esp32/
│   ├── smart_cane_firmware.ino
│   └── esp32_cam_detection.ino
└── supabase/
    └── schema.sql
```

---

## 🚀 Setup Guide

### Step 1 — Supabase Setup

1. Go to [supabase.com](https://supabase.com) → Create project
2. Open **SQL Editor** → paste `supabase/schema.sql` → Run
3. Go to **Authentication** → Enable Email/Password
4. Copy your **Project URL** and **anon key** from Settings → API

### Step 2 — Flutter Setup

```bash
cd smart_cane_app
flutter pub get
```

Edit `lib/main.dart`:
```dart
await Supabase.initialize(
  url: 'https://YOUR_PROJECT.supabase.co',  // ← your URL
  anonKey: 'YOUR_ANON_KEY',                 // ← your key
);
```

Add Google Maps key in `android/app/src/main/AndroidManifest.xml`:
```xml
<meta-data
  android:name="com.google.android.geo.API_KEY"
  android:value="YOUR_GOOGLE_MAPS_API_KEY" />
```

Run the app:
```bash
flutter run
```

### Step 3 — Create a User

In Supabase → Authentication → Users → Add User  
Note the UUID, you'll need it for ESP32 firmware.

### Step 4 — ESP32 Firmware

Open `esp32/smart_cane_firmware.ino` in Arduino IDE.

Install libraries:
- WiFi (built-in)
- HTTPClient (built-in)  
- ArduinoJson
- MPU6050 by Electronic Cats
- TinyGPS++

Update these constants:
```cpp
const char* WIFI_SSID     = "YOUR_WIFI";
const char* WIFI_PASSWORD = "YOUR_PASS";
const char* SUPABASE_URL  = "https://YOUR_PROJECT.supabase.co";
const char* SUPABASE_KEY  = "YOUR_ANON_KEY";
const char* USER_ID       = "USER_UUID_FROM_SUPABASE";
```

Upload to ESP32.

### Step 5 — ESP32-CAM (Optional)

Open `esp32/esp32_cam_detection.ino` in Arduino IDE.  
Board: **AI Thinker ESP32-CAM**

Integrate Edge Impulse model:
1. Train model at [edgeimpulse.com](https://edgeimpulse.com) with your 6 classes
2. Export as Arduino library
3. Include in the sketch and replace `runInference()` body

---

## 🔌 Wiring Diagram

```
ESP32         HC-SR04 (FRONT)
D5    ──────  TRIG
D18   ──────  ECHO

ESP32         HC-SR04 (LEFT)
D19   ──────  TRIG
D21   ──────  ECHO

ESP32         HC-SR04 (RIGHT)
D22   ──────  TRIG
D23   ──────  ECHO

ESP32         MPU6050
D21   ──────  SDA   (shared)
D22   ──────  SCL   (shared)
3.3V  ──────  VCC
GND   ──────  GND

ESP32         NEO-6M GPS
D16   ──────  TX → RX
D17   ──────  RX → TX

ESP32         Vibration Motor x2
D25   ──────  Motor 1 (+)
D26   ──────  Motor 2 (+)

ESP32         Buzzer
D27   ──────  (+)

ESP32         SOS Button
D32   ──────  One terminal
GND   ──────  Other terminal

ESP32         Battery ADC
D34   ──────  Voltage divider middle point
              (Battery+ → 100kΩ → D34 → 100kΩ → GND)
```

---

## 📊 Supabase Database Tables

| Table | Purpose |
|-------|---------|
| `profiles` | User profile + device ID |
| `cane_data` | Live sensor data (updated by ESP32) |
| `alerts` | All alert events |
| `location_history` | GPS trail points |
| `step_history` | Daily step summary |
| `detection_log` | AI object detection log |
| `emergency_contacts` | Caregiver contacts |

---

## 🎨 Design System

| Token | Value |
|-------|-------|
| Background | `#0A0E1A` |
| Surface | `#111827` |
| Primary | `#00D4FF` |
| Secondary | `#7C3AED` |
| Accent | `#10B981` |
| Warning | `#F59E0B` |
| Danger | `#EF4444` |
| Font | Space Grotesk |

---

## 📦 Key Dependencies

```yaml
supabase_flutter: ^2.3.4   # Database + Auth + Realtime
flutter_map: ^6.1.0        # OpenStreetMap (free, no API key)
fl_chart: ^0.67.0          # Step history chart
google_fonts: ^6.2.1       # Space Grotesk font
provider: ^6.1.1           # State management
```

---

## 📋 Development Timeline

| Week | Task |
|------|------|
| 1 | Supabase setup + Flutter project init |
| 2 | Splash, Login, Auth flow |
| 3 | Caregiver Dashboard UI |
| 4 | ESP32 ultrasonic + Supabase integration |
| 5 | GPS tracking + map screen |
| 6 | MPU6050 step counter + fall detection |
| 7 | SOS button + alert system |
| 8 | ESP32-CAM AI detection |
| 9 | Alerts + History screens |
| 10 | Settings, polish, testing |

---

## 🙋 Notes

- Replace `'demo-user-id'` in all screens with `SupabaseService.currentUser?.id ?? ''`
- For production: add proper error handling + loading states
- Test realtime by updating `cane_data` directly in Supabase dashboard
- Use Supabase Edge Functions for push notifications to caregivers

---

*Built with Flutter 3.x + Supabase + ESP32*

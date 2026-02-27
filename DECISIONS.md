# DECISIONS.md — Key Technical Decisions

## Architecture: MVC Pattern

Chose Model-View-Controller to cleanly separate concerns:
- **Models** (`lib/models/`) — Pure data classes with JSON serialization. No business logic.
- **Views** (`lib/views/`) — StatefulWidgets and stateless card widgets. Only responsible for rendering.
- **Controllers** (`lib/controllers/`) — ChangeNotifier classes that manage state, call services, and notify views.

Controllers communicate with views via `addListener`/`notifyListeners` (vanilla Flutter). No external state management package (Provider, Riverpod, GetX) is used — this keeps the dependency count minimal and avoids adding packages beyond what the task permits.

## Storage: Hive

**Choice:** `hive` + `hive_flutter`

**Justification:**
- Lightweight, fast key-value store written in pure Dart
- No native setup required (unlike sqflite which needs SQLite binaries)
- No code generation needed — we store raw `Map<String, dynamic>` objects directly, avoiding `hive_generator` and `build_runner`
- Minimal API surface: `put`, `get`, `delete`, `clear` cover all persistence needs
- Data persists across app restarts automatically
- More structured than `shared_preferences` (which is designed for flat key-value pairs, not nested objects)

**Trade-off:** Hive lacks relational queries (unlike sqflite), but our use case — storing and listing received device snapshots — does not require complex queries. A simple sorted list by timestamp is sufficient.

## Activity Detection: Accelerometer Heuristic

**Choice:** Compute variance of accelerometer magnitude over a 50-sample sliding window.

**Why not ActivityRecognitionClient:**
- Requires Google Play Services as a dependency
- Task specifies "no external dependencies" for sensor access
- Not all Android devices have Google Play Services

**Heuristic thresholds:**
- Variance < 0.5 → "Still"
- Variance < 4.0 → "Walking"
- Variance ≥ 4.0 → "Running"

**Limitation:** This is less accurate than Google's ML-based activity recognition. It can misclassify vehicular vibration as walking. However, it uses real sensor data from the actual accelerometer.

## Peer Discovery: NSD (Network Service Discovery)

**Choice:** Android's built-in `NsdManager` via platform channels.

**Why NSD:**
- Built into Android (no external packages)
- Discovers devices automatically on the same Wi-Fi network
- No manual IP entry required
- Uses mDNS/DNS-SD protocol under the hood

**Service type:** `_devicepulse._tcp.` — a custom service type for this app.

**Limitation:** NSD can be slow to discover (up to 5-10 seconds on some networks). Resolve callbacks may fail intermittently. Self-discovery is filtered by comparing registered service name.

## Data Transfer: TCP Sockets

**Choice:** Plain TCP sockets (`java.net.ServerSocket` / `java.net.Socket`).

**Why:**
- No external libraries needed
- Works on any local network
- Reliable (TCP guarantees delivery)
- Simple request/response pattern: open socket → write JSON → close

**Trade-off:** No encryption. Data is sent in plaintext over the local network. For a production app, TLS would be needed, but the task scope is local-network sharing.

## Platform Channels: Single MethodChannel + Single EventChannel

**Design:**
- One `MethodChannel` (`com.example.battery_health/channel`) handles all request/response calls
- One `EventChannel` (`com.example.battery_health/events`) pushes asynchronous events (peer discovered, peer lost, data received)
- Events are `Map` objects with a `type` field to discriminate event kinds

**Why single channels:** Simplifies the native-Dart contract. All routing is done via method name (MethodChannel) or event type field (EventChannel).

## Sensor Data: All Real Readings

- **Battery:** `BatteryManager` sticky broadcast (temperature, health, level)
- **Steps:** `Sensor.TYPE_STEP_COUNTER` (steps since last boot)
- **Activity:** `Sensor.TYPE_ACCELEROMETER` (real accelerometer samples)
- **Wi-Fi:** `WifiManager.getConnectionInfo()` for SSID/RSSI, `ConnectivityManager` for local IP
- **Cellular:** `TelephonyManager` for carrier name, signal strength, SIM state
- **Device:** `Build.MODEL`, `Build.VERSION.RELEASE`, `Settings.Global.DEVICE_NAME`

No mock or fake values are used anywhere.

## Limitations

1. **Step counter returns 0 on emulator** — `TYPE_STEP_COUNTER` sensor is not available on most emulators. Must test on physical device.
2. **Wi-Fi SSID returns `<unknown ssid>`** without `ACCESS_FINE_LOCATION` permission granted at runtime (Android 8.1+).
3. **Cellular signal strength requires API 28+** (Android 9). On older devices, returns -999.
4. **NSD discovery may take several seconds** — this is an Android platform limitation, not app-specific.
5. **`WifiManager.getConnectionInfo()` is deprecated on Android 12+** — still functional but may be removed in future Android versions. Alternative `NetworkCallback` approach documented in NOTES.md.
6. **No background operation** — the app only collects data while in the foreground. Background services would require a foreground notification and additional complexity.
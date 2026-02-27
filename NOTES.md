# NOTES.md — Design Choices, Rationale, and Implementation Details

## Overall Design

The app follows an MVC architecture with a service layer for platform communication:

```
Views (UI) ←→ Controllers (State) ←→ Services (Platform Bridge) ←→ Native (Android APIs)
                                   ←→ Services (Storage)        ←→ Hive (Local DB)
```

### Data Flow

1. **Dashboard polling:** `DashboardController` starts a 2-second periodic timer. Each tick calls 6 native methods in parallel via `Future.wait`, assembles a `DeviceData` model, and calls `notifyListeners()`.
2. **View updates:** `DashboardView` listens to controller changes and calls `setState()` to rebuild with new data.
3. **Sharing flow:** User taps "Share My Pulse" → `SharingController` starts TCP server, registers NSD service, starts peer discovery → Events arrive via `EventChannel` → Peers appear in UI → User taps send → JSON data sent over TCP → Receiver's `EventChannel` delivers data → `ReceivedDataController` saves to Hive.

## File Structure

```
lib/
├── main.dart                          # Entry point: Hive init, runApp
├── app.dart                           # MaterialApp, owns all 3 controllers, routes
├── models/
│   ├── device_data.dart               # DeviceData — 16 fields, toJson/fromJson
│   └── peer_info.dart                 # PeerInfo — name, host, port
├── controllers/
│   ├── dashboard_controller.dart      # Polls sensors every 2s, exposes DeviceData
│   ├── sharing_controller.dart        # NSD + TCP orchestration, peer list
│   └── received_data_controller.dart  # Hive CRUD for received snapshots
├── services/
│   ├── native_bridge.dart             # MethodChannel + EventChannel wrapper
│   └── storage_service.dart           # Hive box operations
└── views/
    ├── dashboard_view.dart            # Home screen with live cards + share section
    ├── received_data_view.dart        # List of received snapshots (ExpansionTile)
    └── widgets/
        ├── battery_card.dart          # Battery level bar, temp, health
        ├── network_card.dart          # Wi-Fi + Cellular sections
        ├── activity_card.dart         # Steps + activity chip
        ├── device_info_card.dart      # Model, Android version, device name
        └── peer_tile.dart             # Peer ListTile with send button
```

## Native Implementation (MainActivity.kt)

All native code resides in a single `MainActivity.kt` file (~350 lines). It handles:

### Sensor Listeners (Always-On)
- **Step counter:** Registered at app start, caches latest value. `TYPE_STEP_COUNTER` reports cumulative steps since last device boot.
- **Accelerometer:** Continuously samples at `SENSOR_DELAY_GAME` (~20ms). Maintains a sliding window of 50 magnitude samples for activity classification.

### Method Channel Handlers
| Method | Android API | Notes |
|--------|-------------|-------|
| `getBatteryInfo` | `BatteryManager` sticky broadcast | Temperature divided by 10 (API returns tenths of °C) |
| `getStepCount` | `Sensor.TYPE_STEP_COUNTER` | Returns cached value from persistent listener |
| `getActivity` | Accelerometer variance | Thresholds: Still < 0.5, Walking < 4.0, Running ≥ 4.0 |
| `getWifiInfo` | `WifiManager` + `ConnectivityManager` | SSID requires location permission on Android 8.1+ |
| `getCellularInfo` | `TelephonyManager` | Signal strength requires API 28+ |
| `getDeviceInfo` | `Build` + `Settings.Global` | Falls back to `bluetooth_name` then `Build.MODEL` |
| `requestPermissions` | `ActivityCompat` | Requests LOCATION, PHONE, ACTIVITY_RECOGNITION, BODY_SENSORS |
| `startDiscovery` | `NsdManager` | Discovers `_devicepulse._tcp.` services |
| `stopDiscovery` | `NsdManager` | Gracefully handles already-stopped state |
| `startServer` | `ServerSocket(0)` | OS-assigned port; accept loop on background thread |
| `sendData` | `Socket` | TCP write on background thread |
| `registerService` | `NsdManager` | Registers with device name as service name |
| `unregisterService` | `NsdManager` | Cleans up registration |

### Thread Safety
- Accelerometer samples list uses `synchronized` blocks
- Server socket runs on a separate `Thread`
- All `eventSink?.success()` calls wrapped in `runOnUiThread`
- Send operations run on background threads with result callbacks on UI thread

## Peer Discovery Protocol

1. Device starts TCP `ServerSocket` on port 0 (OS assigns available port)
2. Registers NSD service: type `_devicepulse._tcp.`, name = device name, port = server port
3. Starts NSD discovery for same service type
4. On service found: resolves to get IP:port, sends `peerDiscovered` event to Dart
5. On service lost: sends `peerLost` event to Dart
6. Self-discovery filtered by comparing service name to registered name

## Data Transfer Protocol

- **Format:** JSON string over raw TCP
- **Flow:** Open socket → Write entire JSON → Flush → Close socket
- **Receiver:** Accept connection → Read all data → Close → Parse JSON → Emit event

## Persistence

- **Engine:** Hive (`hive_flutter`)
- **Box name:** `received_snapshots`
- **Key:** ISO 8601 timestamp string (unique per snapshot)
- **Value:** Raw `Map<dynamic, dynamic>` (Hive's native storage format)
- **No TypeAdapters:** Avoids `hive_generator` and `build_runner` dependencies
- **Sort:** In-memory sort by timestamp descending on load

## Runtime Permissions

The app requests these permissions at launch:
- `ACCESS_FINE_LOCATION` — Required for Wi-Fi SSID on Android 8.1+
- `READ_PHONE_STATE` — Required for cellular info
- `ACTIVITY_RECOGNITION` — Required for step counter on Android 10+
- `BODY_SENSORS` — Required for step counter on some devices

If permissions are denied, the app still functions but affected data shows defaults (e.g., SSID = "Unknown").

## Known Android Version Caveats

| Feature | Min API | Note |
|---------|---------|------|
| Step counter sensor | 19 (4.4) | Not available on all devices |
| Wi-Fi SSID access | 27 (8.1) | Requires `ACCESS_FINE_LOCATION` |
| Cellular signal dBm | 28 (9.0) | Returns -999 on older devices |
| `ACTIVITY_RECOGNITION` perm | 29 (10) | Manifest-only on older versions |
| `WifiManager.getConnectionInfo()` | Deprecated 31 (12) | Still works; future versions may require `NetworkCallback` |

## Testing

- **Must test on physical Android device** — Emulators lack most sensors
- **Two devices on same Wi-Fi** needed for peer discovery testing
- **Grant all permissions** when prompted for full functionality
package com.example.device_pulse

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.ConnectivityManager
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.os.BatteryManager
import android.os.Build
import android.provider.Settings
import android.telephony.TelephonyManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.BufferedWriter
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.Inet4Address
import java.net.ServerSocket
import java.net.Socket
import kotlin.math.pow
import kotlin.math.sqrt

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.example.battery_health/channel"
        private const val EVENT_CHANNEL = "com.example.battery_health/events"
        private const val SERVICE_TYPE = "_devicepulse._tcp."
        private const val PERMISSION_REQUEST_CODE = 1001
    }

    private var eventSink: EventChannel.EventSink? = null
    private var nsdManager: NsdManager? = null
    private var serverSocket: ServerSocket? = null
    private var discoveryListener: NsdManager.DiscoveryListener? = null
    private var registrationListener: NsdManager.RegistrationListener? = null
    private var registeredServiceName: String? = null

    // Sensor state
    private var sensorManager: SensorManager? = null
    private var lastStepCount: Int = 0
    private var stepCountListener: SensorEventListener? = null
    private var accelerometerListener: SensorEventListener? = null
    private val accelSamples = mutableListOf<Float>()

    // Permission result callback
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getBatteryInfo" -> handleGetBatteryInfo(result)
                    "getStepCount" -> handleGetStepCount(result)
                    "getActivity" -> handleGetActivity(result)
                    "getWifiInfo" -> handleGetWifiInfo(result)
                    "getCellularInfo" -> handleGetCellularInfo(result)
                    "getDeviceInfo" -> handleGetDeviceInfo(result)
                    "requestPermissions" -> handleRequestPermissions(result)
                    "startDiscovery" -> handleStartDiscovery(result)
                    "stopDiscovery" -> handleStopDiscovery(result)
                    "startServer" -> handleStartServer(result)
                    "sendData" -> handleSendData(call, result)
                    "registerService" -> handleRegisterService(call, result)
                    "unregisterService" -> handleUnregisterService(result)
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        startSensorListeners()
    }

    // ── Sensors ──────────────────────────────────────────────────────────

    private fun startSensorListeners() {
        // Step counter
        val stepSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (stepSensor != null) {
            stepCountListener = object : SensorEventListener {
                override fun onSensorChanged(event: SensorEvent) {
                    lastStepCount = event.values[0].toInt()
                }

                override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {}
            }
            sensorManager?.registerListener(
                stepCountListener, stepSensor, SensorManager.SENSOR_DELAY_NORMAL
            )
        }

        // Accelerometer for activity detection
        val accelSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (accelSensor != null) {
            accelerometerListener = object : SensorEventListener {
                override fun onSensorChanged(event: SensorEvent) {
                    val magnitude = sqrt(
                        event.values[0].toDouble().pow(2) +
                                event.values[1].toDouble().pow(2) +
                                event.values[2].toDouble().pow(2)
                    ).toFloat()
                    synchronized(accelSamples) {
                        accelSamples.add(magnitude)
                        if (accelSamples.size > 50) accelSamples.removeAt(0)
                    }
                }

                override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {}
            }
            sensorManager?.registerListener(
                accelerometerListener, accelSensor, SensorManager.SENSOR_DELAY_GAME
            )
        }
    }

    // ── Battery ──────────────────────────────────────────────────────────

    private fun handleGetBatteryInfo(result: MethodChannel.Result) {
        try {
            val intentFilter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)
            val batteryStatus: Intent? = registerReceiver(null, intentFilter)

            if (batteryStatus == null) {
                result.success(
                    mapOf(
                        "temperature" to 0.0,
                        "health" to "Unknown",
                        "level" to 0
                    )
                )
                return
            }

            val temp =
                batteryStatus.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) / 10.0
            val level = batteryStatus.getIntExtra(BatteryManager.EXTRA_LEVEL, 0)
            val scale = batteryStatus.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
            val levelPercent = (level * 100) / scale

            val healthInt = batteryStatus.getIntExtra(BatteryManager.EXTRA_HEALTH, 0)
            val health = when (healthInt) {
                BatteryManager.BATTERY_HEALTH_GOOD -> "Good"
                BatteryManager.BATTERY_HEALTH_OVERHEAT -> "Overheat"
                BatteryManager.BATTERY_HEALTH_DEAD -> "Dead"
                BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE -> "Over Voltage"
                BatteryManager.BATTERY_HEALTH_COLD -> "Cold"
                BatteryManager.BATTERY_HEALTH_UNSPECIFIED_FAILURE -> "Failure"
                else -> "Unknown"
            }

            result.success(
                mapOf(
                    "temperature" to temp,
                    "health" to health,
                    "level" to levelPercent
                )
            )
        } catch (e: Exception) {
            result.error("BATTERY_ERROR", e.message, null)
        }
    }

    // ── Step Count ───────────────────────────────────────────────────────

    private fun handleGetStepCount(result: MethodChannel.Result) {
        result.success(mapOf("stepCount" to lastStepCount))
    }

    // ── Activity Detection ───────────────────────────────────────────────

    private fun handleGetActivity(result: MethodChannel.Result) {
        synchronized(accelSamples) {
            if (accelSamples.size < 10) {
                result.success(mapOf("activity" to "Unknown"))
                return
            }
            val mean = accelSamples.average()
            val variance = accelSamples.map { (it - mean).pow(2) }.average()
            val activity = when {
                variance < 0.5 -> "Still"
                variance < 4.0 -> "Walking"
                else -> "Running"
            }
            result.success(mapOf("activity" to activity))
        }
    }

    // ── Wi-Fi ────────────────────────────────────────────────────────────

    @Suppress("DEPRECATION")
    private fun handleGetWifiInfo(result: MethodChannel.Result) {
        try {
            val wifiManager =
                applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            val info = wifiManager.connectionInfo
            val ssid = info?.ssid?.replace("\"", "") ?: "Unknown"
            val rssi = info?.rssi ?: 0

            val connectivityManager =
                getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val network = connectivityManager.activeNetwork
            val linkProps = connectivityManager.getLinkProperties(network)
            val localIp = linkProps?.linkAddresses
                ?.firstOrNull { it.address is Inet4Address }
                ?.address?.hostAddress ?: "Unknown"

            result.success(
                mapOf(
                    "ssid" to ssid,
                    "rssi" to rssi,
                    "localIp" to localIp
                )
            )
        } catch (e: Exception) {
            result.error("WIFI_ERROR", e.message, null)
        }
    }

    // ── Cellular ─────────────────────────────────────────────────────────

    private fun handleGetCellularInfo(result: MethodChannel.Result) {
        try {
            val telephonyManager =
                getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            val carrierName = telephonyManager.networkOperatorName ?: "Unknown"

            val simState = when (telephonyManager.simState) {
                TelephonyManager.SIM_STATE_READY -> "Ready"
                TelephonyManager.SIM_STATE_ABSENT -> "Absent"
                TelephonyManager.SIM_STATE_PIN_REQUIRED -> "PIN Required"
                TelephonyManager.SIM_STATE_PUK_REQUIRED -> "PUK Required"
                TelephonyManager.SIM_STATE_NETWORK_LOCKED -> "Network Locked"
                else -> "Unknown"
            }

            var signalDbm = -999
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                try {
                    val signalStrength = telephonyManager.signalStrength
                    signalStrength?.cellSignalStrengths?.firstOrNull()?.let {
                        signalDbm = it.dbm
                    }
                } catch (_: SecurityException) {
                    // Permission not granted
                }
            }

            result.success(
                mapOf(
                    "carrier" to carrierName,
                    "signalStrengthDbm" to signalDbm,
                    "simState" to simState
                )
            )
        } catch (e: Exception) {
            result.error("CELLULAR_ERROR", e.message, null)
        }
    }

    // ── Device Info ──────────────────────────────────────────────────────

    private fun handleGetDeviceInfo(result: MethodChannel.Result) {
        try {
            val model = Build.MODEL ?: "Unknown"
            val androidVersion = Build.VERSION.RELEASE ?: "Unknown"
            val deviceName = try {
                Settings.Global.getString(contentResolver, Settings.Global.DEVICE_NAME)
                    ?: Settings.Secure.getString(contentResolver, "bluetooth_name")
                    ?: Build.MODEL
                    ?: "Unknown"
            } catch (_: Exception) {
                Build.MODEL ?: "Unknown"
            }

            result.success(
                mapOf(
                    "model" to model,
                    "androidVersion" to androidVersion,
                    "deviceName" to deviceName
                )
            )
        } catch (e: Exception) {
            result.error("DEVICE_ERROR", e.message, null)
        }
    }

    // ── Runtime Permissions ──────────────────────────────────────────────

    private fun handleRequestPermissions(result: MethodChannel.Result) {
        val permissions = mutableListOf(
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.READ_PHONE_STATE,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            permissions.add(Manifest.permission.ACTIVITY_RECOGNITION)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT_WATCH) {
            permissions.add(Manifest.permission.BODY_SENSORS)
        }

        val needed = permissions.filter {
            ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED
        }

        if (needed.isEmpty()) {
            result.success(true)
            return
        }

        permissionResult = result
        ActivityCompat.requestPermissions(
            this, needed.toTypedArray(), PERMISSION_REQUEST_CODE
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val allGranted = grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            permissionResult?.success(allGranted)
            permissionResult = null
        }
    }

    // ── NSD Discovery ────────────────────────────────────────────────────

    private fun handleStartDiscovery(result: MethodChannel.Result) {
        try {
            if (nsdManager == null) {
                nsdManager = getSystemService(Context.NSD_SERVICE) as NsdManager
            }

            discoveryListener = object : NsdManager.DiscoveryListener {
                override fun onDiscoveryStarted(serviceType: String) {}
                override fun onDiscoveryStopped(serviceType: String) {}

                override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                    // Skip self
                    if (serviceInfo.serviceName == registeredServiceName) return

                    nsdManager?.resolveService(
                        serviceInfo,
                        object : NsdManager.ResolveListener {
                            override fun onResolveFailed(
                                si: NsdServiceInfo, errorCode: Int
                            ) {
                            }

                            override fun onServiceResolved(si: NsdServiceInfo) {
                                val peerMap = mapOf(
                                    "type" to "peerDiscovered",
                                    "name" to si.serviceName,
                                    "host" to (si.host?.hostAddress ?: ""),
                                    "port" to si.port
                                )
                                runOnUiThread { eventSink?.success(peerMap) }
                            }
                        })
                }

                override fun onServiceLost(serviceInfo: NsdServiceInfo) {
                    val peerMap = mapOf(
                        "type" to "peerLost",
                        "name" to serviceInfo.serviceName
                    )
                    runOnUiThread { eventSink?.success(peerMap) }
                }

                override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {}
                override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {}
            }

            nsdManager?.discoverServices(
                SERVICE_TYPE, NsdManager.PROTOCOL_DNS_SD, discoveryListener
            )
            result.success(null)
        } catch (e: Exception) {
            result.error("DISCOVERY_ERROR", e.message, null)
        }
    }

    private fun handleStopDiscovery(result: MethodChannel.Result) {
        try {
            discoveryListener?.let { nsdManager?.stopServiceDiscovery(it) }
            discoveryListener = null
            result.success(null)
        } catch (e: Exception) {
            result.success(null) // Gracefully ignore stop errors
        }
    }

    // ── TCP Server ───────────────────────────────────────────────────────

    private fun handleStartServer(result: MethodChannel.Result) {
        Thread {
            try {
                serverSocket = ServerSocket(0)
                val port = serverSocket!!.localPort
                runOnUiThread { result.success(port) }

                while (!serverSocket!!.isClosed) {
                    try {
                        val client = serverSocket!!.accept()
                        val reader =
                            BufferedReader(InputStreamReader(client.getInputStream()))
                        val data = reader.readText()
                        client.close()

                        if (data.isNotEmpty()) {
                            runOnUiThread {
                                eventSink?.success(
                                    mapOf(
                                        "type" to "dataReceived",
                                        "data" to data
                                    )
                                )
                            }
                        }
                    } catch (_: Exception) {
                        break
                    }
                }
            } catch (e: Exception) {
                runOnUiThread { result.error("SERVER_ERROR", e.message, null) }
            }
        }.start()
    }

    // ── TCP Send ─────────────────────────────────────────────────────────

    private fun handleSendData(call: MethodCall, result: MethodChannel.Result) {
        val host = call.argument<String>("host")!!
        val port = call.argument<Int>("port")!!
        val data = call.argument<String>("data")!!

        Thread {
            try {
                val socket = Socket(host, port)
                val writer =
                    BufferedWriter(OutputStreamWriter(socket.getOutputStream()))
                writer.write(data)
                writer.flush()
                socket.close()
                runOnUiThread { result.success(null) }
            } catch (e: Exception) {
                runOnUiThread { result.error("SEND_ERROR", e.message, null) }
            }
        }.start()
    }

    // ── NSD Registration ─────────────────────────────────────────────────

    private fun handleRegisterService(call: MethodCall, result: MethodChannel.Result) {
        try {
            val name = call.argument<String>("name")!!
            val port = call.argument<Int>("port")!!

            if (nsdManager == null) {
                nsdManager = getSystemService(Context.NSD_SERVICE) as NsdManager
            }

            val serviceInfo = NsdServiceInfo().apply {
                serviceName = name
                serviceType = SERVICE_TYPE
                setPort(port)
            }

            registrationListener = object : NsdManager.RegistrationListener {
                override fun onRegistrationFailed(si: NsdServiceInfo, errorCode: Int) {
                    runOnUiThread {
                        result.error("REG_ERROR", "Registration failed: $errorCode", null)
                    }
                }

                override fun onServiceRegistered(si: NsdServiceInfo) {
                    registeredServiceName = si.serviceName
                    runOnUiThread { result.success(null) }
                }

                override fun onUnregistrationFailed(si: NsdServiceInfo, errorCode: Int) {}
                override fun onServiceUnregistered(si: NsdServiceInfo) {}
            }

            nsdManager?.registerService(
                serviceInfo, NsdManager.PROTOCOL_DNS_SD, registrationListener
            )
        } catch (e: Exception) {
            result.error("REG_ERROR", e.message, null)
        }
    }

    private fun handleUnregisterService(result: MethodChannel.Result) {
        try {
            registrationListener?.let { nsdManager?.unregisterService(it) }
            registrationListener = null
            registeredServiceName = null
            result.success(null)
        } catch (e: Exception) {
            result.success(null)
        }
    }

    // ── Cleanup ──────────────────────────────────────────────────────────

    override fun onDestroy() {
        stepCountListener?.let { sensorManager?.unregisterListener(it) }
        accelerometerListener?.let { sensorManager?.unregisterListener(it) }
        try {
            serverSocket?.close()
        } catch (_: Exception) {
        }
        try {
            discoveryListener?.let { nsdManager?.stopServiceDiscovery(it) }
        } catch (_: Exception) {
        }
        try {
            registrationListener?.let { nsdManager?.unregisterService(it) }
        } catch (_: Exception) {
        }
        super.onDestroy()
    }
}

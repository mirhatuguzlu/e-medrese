package com.emedrese.e_medrese

import android.app.Activity
import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.view.Surface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "e_medrese/compass")
            .setStreamHandler(Compass(this))
    }
}

/** Telefonun baktığı yönü gerçek kuzeye göre derece olarak yollar (kıble). */
private class Compass(private val activity: Activity) :
    EventChannel.StreamHandler, SensorEventListener {
    private val sensors = activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var events: EventChannel.EventSink? = null
    private var declination = 0f

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (sensor == null) {
            sink.error("no_sensor", "Pusula sensörü yok", null)
            return
        }
        val place = arguments as? Map<*, *>
        val lat = (place?.get("lat") as? Number)?.toFloat() ?: 39f
        val lon = (place?.get("lon") as? Number)?.toFloat() ?: 35f
        declination = GeomagneticField(lat, lon, 0f, System.currentTimeMillis()).declination
        events = sink
        sensors.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        sensors.unregisterListener(this)
        events = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val device = FloatArray(9)
        SensorManager.getRotationMatrixFromVector(device, event.values)
        // Ekran yan çevrilince "yukarı" telefonun başka bir kenarıdır.
        val (x, y) = when (screenRotation()) {
            Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_180 -> SensorManager.AXIS_MINUS_X to SensorManager.AXIS_MINUS_Y
            Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        val screen = FloatArray(9)
        SensorManager.remapCoordinateSystem(device, x, y, screen)
        val azimuth = SensorManager.getOrientation(screen, FloatArray(3))[0]
        val heading = Math.toDegrees(azimuth.toDouble()) + declination
        events?.success((heading + 360) % 360)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private fun screenRotation(): Int? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display?.rotation
        } else {
            @Suppress("DEPRECATION")
            activity.windowManager.defaultDisplay.rotation
        }
}

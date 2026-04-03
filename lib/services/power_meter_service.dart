import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class PowerMeterService {
  final BluetoothDevice device;

  static const String batteryServiceUuid = "180f";
  static const String batteryLevelCharUuid = "2a19";
  static const String cyclingPowerServiceUuid = "1818";
  static const String powerMeasurementCharUuid = "2a63"; // Den med Notify (N)

  PowerMeterService(this.device);

  // --- BATTERI (Læs én gang) ---
  Future<int?> getBatteryLevel() async {
    try {
      List<BluetoothService> services = await device.discoverServices();
      final service = services.firstWhere((s) => s.uuid.toString().contains(batteryServiceUuid));
      final characteristic = service.characteristics.firstWhere((c) => c.uuid.toString().contains(batteryLevelCharUuid));
      final value = await characteristic.read();
      return value.isNotEmpty ? value[0] : null;
    } catch (e) {
      print("Fejl ved batteri: $e");
      return null;
    }
  }

  // --- WATT (Stream af data) ---
  Stream<int> getPowerStream() async* {
    List<BluetoothService> services = await device.discoverServices();
    
    // 1. Find Power Service (1818)
    final service = services.firstWhere(
      (s) => s.uuid.toString().contains(cyclingPowerServiceUuid)
    );

    // 2. Find Power Measurement Characteristic (2A63)
    final characteristic = service.characteristics.firstWhere(
      (c) => c.uuid.toString().contains(powerMeasurementCharUuid)
    );

    // 3. Fortæl enheden at den skal begynde at sende data (Notify)
    await characteristic.setNotifyValue(true);

    // 4. "Map" den rå byte-strøm til læsbare watt-tal
    yield* characteristic.lastValueStream.map((bytes) {
      return _decodeWatts(bytes);
    });
  }

  // --- DEKODNING (Binær logik) ---
  int _decodeWatts(List<int> data) {
    if (data.length < 4) return 0;

    // Bluetooth pakke struktur for 2A63:
    // Byte 0-1: Flags (fortæller hvad pakken indeholder)
    // Byte 2-3: Watt (Selve effekten i "Instantaneous Power")
    
    // Vi bruger Little Endian (hvor den mindst betydende byte kommer først)
    // Svarer til: byteLow + (byteHigh * 256)
    int watt = data[2] | (data[3] << 8);
    return watt;
  }
}
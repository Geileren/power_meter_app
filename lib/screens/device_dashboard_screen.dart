import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:geolocator/geolocator.dart';
import "../services/power_meter_service.dart";
import "../services/ride_service.dart";
import "../services/gps_service.dart";
import "../widgets/battery_display.dart";
import "device_service_screen.dart";

class DeviceDashboardScreen extends StatefulWidget {
  final BluetoothDevice? device;
  const DeviceDashboardScreen({super.key, this.device});

  @override
  State<DeviceDashboardScreen> createState() => _DeviceDashboardScreenState();
}

class _DeviceDashboardScreenState extends State<DeviceDashboardScreen> {
  String status = 'Disconnected';
  late PowerMeterService _powerService;
  final RideService _rideService = RideService();
  final GpsService _gpsService = GpsService();
  
  int? _currentBattery;
  int? _latestPower;
  double _speed = 0.0;
  double _distance = 0.0;
  Position? _lastPosition;

  StreamSubscription<int>? _powerSubscription;

  @override
  void initState() {
    super.initState();
    _startRideSession();
    if (widget.device != null) {
      _powerService = PowerMeterService(widget.device!);
      _connectAndDiscover();
    } else {
      setState(() => status = 'GPS Tracking Only');
    }
  }

  Future<void> _connectAndDiscover() async {
    if (widget.device == null) return;
    try {
      setState(() => status = 'Connecting...');
      if (widget.device!.connectionState != BluetoothConnectionState.connected) {
        await widget.device!.connect();
      }
      setState(() => status = 'Discovering Services...');

      await widget.device!.discoverServices();

      setState(() => status = 'Connected');
      _fetchBattery();
      _setupPowerStream();
    } catch (e) {
      setState(() => status = 'Error: $e');
    }
  }

  void _startRideSession() async {
    await _rideService.startRide();
    
    final hasPermission = await _gpsService.checkPermissions();
    if (hasPermission) {
      _gpsService.startTracking((position) {
        if (_lastPosition != null) {
          _distance += Geolocator.distanceBetween(
            _lastPosition!.latitude,
            _lastPosition!.longitude,
            position.latitude,
            position.longitude,
          );
        }
        _lastPosition = position;
        
        setState(() {
          _speed = position.speed * 3.6; // Convert m/s to km/h
        });

        _rideService.recordData(
          power: _latestPower?.toDouble(),
          position: position,
        );
      });
    }
  }

  void _fetchBattery() async {
    final val = await _powerService.getBatteryLevel();
    setState(() => _currentBattery = val);
  }

  void _setupPowerStream() {
    _powerSubscription = _powerService.getPowerStream().listen((watt) {
      setState(() {
        _latestPower = watt;
      });
      _rideService.recordData(power: watt.toDouble(), position: _lastPosition);
    });
  }

  @override
  void dispose() {
    _powerSubscription?.cancel();
    _gpsService.stopTracking();
    _rideService.stopRide();
    widget.device?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device?.platformName.isEmpty ?? true 
            ? 'Ride Dashboard' 
            : widget.device!.platformName),
      ),
      body: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.device != null) BatteryDisplay(level: _currentBattery),
            const SizedBox(height: 20),
            if (widget.device != null)
              Column(
                children: [
                  Text(
                    _latestPower != null ? '$_latestPower' : '--',
                    style: TextStyle(
                      fontSize: 80,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const Text('WATT', style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatTile('Speed', _speed.toStringAsFixed(1), 'km/h'),
                _buildStatTile('Distance', (_distance / 1000).toStringAsFixed(2), 'km'),
              ],
            ),
            const SizedBox(height: 30),
            Text(
              'Status: $status',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.stop),
                      label: const Text('Stop Ride'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  if (widget.device != null) const SizedBox(height: 16),
                ],
              ),
            ),
            if (widget.device != null) ElevatedButton.icon(
              onPressed: status == 'Connected' 
                ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DeviceServiceScreen(device: widget.device!),
                      ),
                    );
                  }
                : null,
              icon: const Icon(Icons.settings_bluetooth),
              label: const Text('View Device Services'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, String unit) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: Colors.grey)),
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text(unit, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
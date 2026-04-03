import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:fl_chart/fl_chart.dart';
import "../services/power_meter_service.dart";
import "../widgets/battery_display.dart";
import "../models/watt_point.dart";
import "device_service_screen.dart";

class DeviceDashboardScreen extends StatefulWidget {
  final BluetoothDevice device;
  const DeviceDashboardScreen({super.key, required this.device});

  @override
  State<DeviceDashboardScreen> createState() => _DeviceDashboardScreenState();
}

class _DeviceDashboardScreenState extends State<DeviceDashboardScreen> {
  String status = 'Disconnected';
  late PowerMeterService _powerService;
  int? _currentBattery;
  int? _latestPower;
  final List<WattPoint> _history = [];
  StreamSubscription<int>? _powerSubscription;

  @override
  void initState() {
    super.initState();
    _powerService = PowerMeterService(widget.device);
    _connectAndDiscover();
  }

  Future<void> _connectAndDiscover() async {
    try {
      setState(() => status = 'Connecting...');
      await widget.device.connect();
      setState(() => status = 'Discovering Services...');

      await widget.device.discoverServices();

      setState(() => status = 'Connected');
      _fetchBattery();
      _setupPowerStream();
    } catch (e) {
      setState(() => status = 'Error: $e');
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
        _history.add(WattPoint(DateTime.now(), watt));
        // Keep only the last 30 points for the graph
        if (_history.length > 30) _history.removeAt(0);
      });
    });
  }

  @override
  void dispose() {
    _powerSubscription?.cancel();
    widget.device.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.platformName.isEmpty ? 'Device Dashboard' : widget.device.platformName),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BatteryDisplay(level: _currentBattery),
            const SizedBox(height: 20),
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
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                height: 150,
                child: _history.isEmpty
                    ? const Center(child: Text("Waiting for power data..."))
                    : LineChart(
                        LineChartData(
                          gridData: const FlGridData(show: false),
                          titlesData: const FlTitlesData(show: false),
                          borderData: FlBorderData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              spots: _history
                                  .asMap()
                                  .entries
                                  .map((e) => FlSpot(e.key.toDouble(), e.value.watts.toDouble()))
                                  .toList(),
                              isCurved: true,
                              color: Theme.of(context).colorScheme.primary,
                              barWidth: 4,
                              isStrokeCapRound: true,
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(
                                show: true,
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Status: $status',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: status == 'Connected' 
                ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DeviceServiceScreen(device: widget.device),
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
}
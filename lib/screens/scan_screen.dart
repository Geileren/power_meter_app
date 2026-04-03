import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'device_dashboard_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  List<ScanResult> scanResults = [];
  bool isScanning = false;

  @override
  void initState() {
    super.initState();
    _requestPermissions();

    // Listen to scan results
    FlutterBluePlus.scanResults.listen((results) {
      setState(() => scanResults = results);
    });

    // Listen to scan state
    FlutterBluePlus.isScanning.listen((scanning) {
      setState(() => isScanning = scanning);
    });
  }

  Future<void> _requestPermissions() async {
    await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
  }

  void _startScan() {
    scanResults.clear();
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find Power Meter')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton(
              onPressed: isScanning ? null : _startScan,
              child: Text(isScanning ? 'Scanning...' : 'Start Scan'),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: scanResults.length,
              itemBuilder: (context, index) {
                final result = scanResults[index];
                final name = result.device.platformName.isNotEmpty
                    ? result.device.platformName
                    : 'Unknown Device';
                return ListTile(
                  title: Text(name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(result.device.remoteId.toString()),
                      Text('Services: ${result.advertisementData.serviceUuids.join(', ')}'),
                    ],
                  ),
                  trailing: Text('${result.rssi} dBm'),
                  isThreeLine: true,
                  onTap: () async {
                    // Stop scanning before attempting to connect
                    FlutterBluePlus.stopScan();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Connecting to $name...')),
                    );
                    try {
                      await result.device.connect();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Connected to $name')),
                      );
                      // Pop ScanScreen to return to HomeScreen
                      // The HomeScreen will then refresh its connected devices.
                      Navigator.pop(context);
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to connect to $name: $e')),
                      );
                      // Optionally, you might want to restart the scan here or allow the user to try again.
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
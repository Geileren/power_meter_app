import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import "../services/power_meter_service.dart";

class DeviceServiceScreen extends StatefulWidget {
  final BluetoothDevice device;
  const DeviceServiceScreen({super.key, required this.device});

  @override
  State<DeviceServiceScreen> createState() => _DeviceServiceScreenState();
}

class _DeviceServiceScreenState extends State<DeviceServiceScreen> {
  String status = 'Disconnected';
  List<BluetoothService> services = [];
  late PowerMeterService _powerService;

  @override
  void initState() {
    super.initState();
    _connectAndDiscover();
    _powerService = PowerMeterService(widget.device);
  }

  Future<void> _connectAndDiscover() async {
    try {
      setState(() => status = 'Connecting...');
      await widget.device.connect();
      setState(() => status = 'Discovering Services...');

      // Finder alle services på enheden
      List<BluetoothService> discoveredServices = await widget.device.discoverServices();

      setState(() {
        services = discoveredServices;
        status = 'Connected';
      });
    } catch (e) {
      setState(() => status = 'Error: $e');
    }
  }

  // En lille hjælper til at gøre de kendte UUID'er læselige
  String _lookupUuid(String uuid) {
    if (uuid.contains('1818')) return 'Cycling Power Service';
    if (uuid.contains('180f')) return 'Battery Service';
    if (uuid.contains('180a')) return 'Device Information';
    if (uuid.contains('1816')) return 'Cycling Speed and Cadence';
    return 'Unknown Service';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.platformName.isEmpty ? 'Device' : widget.device.platformName),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.withOpacity(0.1),
            width: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Status: $status', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: services.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: services.length,
                    itemBuilder: (context, index) {
                      final service = services[index];
                      return ExpansionTile(
                        title: Text(_lookupUuid(service.uuid.toString())),
                        subtitle: Text(service.uuid.toString().toUpperCase()),
                        children: service.characteristics.map((c) {
                          return ListTile(
                            title: const Text('Characteristic'),
                            subtitle: Text(c.uuid.toString().toUpperCase()),
                            trailing: _buildPropertiesBadge(c),
                          );
                        }).toList(),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // Viser hvad man kan med den pågældende characteristic (Read, Write, Notify)
  Widget _buildPropertiesBadge(BluetoothCharacteristic c) {
    List<String> props = [];
    if (c.properties.read) props.add('R');
    if (c.properties.write) props.add('W');
    if (c.properties.notify) props.add('N');
    if (c.properties.indicate) props.add('I');
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(props.join('/'), style: const TextStyle(fontSize: 12)),
    );
  }
}
import 'package:flutter/material.dart';

class BatteryDisplay extends StatelessWidget {
  final int? level;

  const BatteryDisplay({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    // Bestem farve baseret på batteriniveau
    Color batteryColor = Colors.green;
    if (level != null && level! < 20) batteryColor = Colors.red;

    return Column(
      children: [
        Icon(
          level == null ? Icons.battery_unknown : Icons.battery_charging_full,
          size: 40,
          color: batteryColor,
        ),
        Text(
          level != null ? "$level%" : "Henter...",
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
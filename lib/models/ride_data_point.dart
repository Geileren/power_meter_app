class RideDataPoint {
  final DateTime timestamp;
  final double? power;
  final double? latitude;
  final double? longitude;
  final double? altitude;
  final double? speed;
  final double? distance;

  RideDataPoint({
    required this.timestamp,
    this.power,
    this.latitude,
    this.longitude,
    this.altitude,
    this.speed,
    this.distance,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        if (power != null) 'power': power,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (altitude != null) 'altitude': altitude,
        if (speed != null) 'speed': speed,
        if (distance != null) 'distance': distance,
      };
}
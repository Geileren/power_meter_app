enum RideStatus { recording, completed }

class RideMetadata {
  final String id;
  final DateTime startTime;
  DateTime? endTime;
  RideStatus status;
  final String dataFileName;
  double totalDistance;
  double avgPower;

  RideMetadata({
    required this.id,
    required this.startTime,
    this.endTime,
    this.status = RideStatus.recording,
    required this.dataFileName,
    this.totalDistance = 0.0,
    this.avgPower = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'status': status.name,
        'dataFileName': dataFileName,
        'totalDistance': totalDistance,
        'avgPower': avgPower,
      };

  factory RideMetadata.fromJson(Map<String, dynamic> json) => RideMetadata(
        id: json['id'],
        startTime: DateTime.parse(json['startTime']),
        endTime: json['endTime'] != null ? DateTime.parse(json['endTime']) : null,
        status: RideStatus.values.byName(json['status']),
        dataFileName: json['dataFileName'],
        totalDistance: (json['totalDistance'] ?? 0.0).toDouble(),
        avgPower: (json['avgPower'] ?? 0.0).toDouble(),
      );
}
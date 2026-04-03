import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/ride_metadata.dart';
import '../models/ride_data_point.dart';
import 'package:geolocator/geolocator.dart';

class RideService {
  static const String _indexFile = 'rides_index.json';
  RideMetadata? _activeRide;
  File? _activeDataFile;

  // State tracking for the current active ride
  Position? _lastPosition;
  double _totalDistance = 0.0;
  double _powerSum = 0.0;
  int _powerCount = 0;

  Future<Directory> _getStorageDir() async {
    if (kIsWeb) throw UnsupportedError('File storage not supported on Web.');
    final docDir = await getApplicationDocumentsDirectory();
    final rideDir = Directory('${docDir.path}/rides');
    if (!await rideDir.exists()) await rideDir.create(recursive: true);
    return rideDir;
  }

  Future<File> _getIndexFile() async {
    final dir = await _getStorageDir();
    return File('${dir.path}/$_indexFile');
  }

  /// Loads the list of all recorded rides
  Future<List<RideMetadata>> getRideHistory() async {
    try {
      final file = await _getIndexFile();
      if (!await file.exists()) return [];
      final content = await file.readAsString();
      final List<dynamic> jsonList = jsonDecode(content);
      return jsonList.map((e) => RideMetadata.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error loading history: $e');
      return [];
    }
  }

  /// Starts a new ride recording session
  Future<void> startRide() async {
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();
    final fileName = 'ride_$id.jsonl';
    final dir = await _getStorageDir();

    _activeRide = RideMetadata(
      id: id,
      startTime: now,
      dataFileName: fileName,
    );

    _lastPosition = null;
    _totalDistance = 0.0;
    _powerSum = 0.0;
    _powerCount = 0;

    _activeDataFile = File('${dir.path}/$fileName');
    await _activeDataFile!.create();

    final history = await getRideHistory();
    history.add(_activeRide!);
    await _saveIndex(history);
  }

  /// Records a comprehensive data point. Supports power and GPS data.
  Future<void> recordData({double? power, Position? position}) async {
    if (_activeRide == null || _activeDataFile == null) return;

    if (position != null) {
      if (_lastPosition != null) {
        // Calculate distance between current and last point
        _totalDistance += Geolocator.distanceBetween(
          _lastPosition!.latitude,
          _lastPosition!.longitude,
          position.latitude,
          position.longitude,
        );
      }
      _lastPosition = position;
    }

    if (power != null) {
      _powerSum += power;
      _powerCount++;
    }

    final point = RideDataPoint(
      timestamp: DateTime.now(),
      power: power,
      latitude: position?.latitude,
      longitude: position?.longitude,
      altitude: position?.altitude,
      speed: position?.speed,
      distance: _totalDistance,
    );

    // Append line to JSONL file
    await _activeDataFile!.writeAsString(
      '${jsonEncode(point.toJson())}\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  /// Finalizes the current ride
  Future<void> stopRide() async {
    if (_activeRide == null) return;

    _activeRide!.endTime = DateTime.now();
    _activeRide!.status = RideStatus.completed;
    _activeRide!.totalDistance = _totalDistance;
    _activeRide!.avgPower = _powerCount > 0 ? _powerSum / _powerCount : 0.0;

    final history = await getRideHistory();
    final index = history.indexWhere((r) => r.id == _activeRide!.id);
    if (index != -1) history[index] = _activeRide!;

    await _saveIndex(history);
    _activeRide = null;
    _activeDataFile = null;
  }

  Future<void> _saveIndex(List<RideMetadata> list) async {
    final file = await _getIndexFile();
    await file.writeAsString(jsonEncode(list.map((e) => e.toJson()).toList()));
  }
}
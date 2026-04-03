import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';

class GpsService {
  StreamSubscription<Position>? _positionSubscription;

  /// Checks and requests location permissions.
  Future<bool> checkPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }

    if (permission == LocationPermission.deniedForever) return false;

    return true;
  }

  /// Starts listening to GPS updates.
  /// [onPositionChanged] callback is triggered every time a new position is acquired.
  void startTracking(Function(Position) onPositionChanged) {
    _positionSubscription?.cancel();

    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // Update every 5 meters to save battery/file size
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position position) {
      onPositionChanged(position);
    }, onError: (e) {
      debugPrint('GPS Error: $e');
    });
  }

  /// Stops listening to GPS updates.
  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }
}
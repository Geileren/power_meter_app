import 'package:flutter/material.dart';
import '../services/ride_service.dart';
import '../models/ride_metadata.dart';

class RideHistoryScreen extends StatelessWidget {
  const RideHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final RideService rideService = RideService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Previous Rides'),
      ),
      body: FutureBuilder<List<RideMetadata>>(
        future: rideService.getRideHistory(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('No rides recorded yet.', style: TextStyle(color: Colors.grey)),
            );
          }

          final rides = snapshot.data!.reversed.toList(); // Newest first

          return ListView.builder(
            itemCount: rides.length,
            itemBuilder: (context, index) {
              final ride = rides[index];
              final dateStr = "${ride.startTime.day}/${ride.startTime.month}/${ride.startTime.year}";
              final distanceKm = (ride.totalDistance / 1000).toStringAsFixed(2);
              
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.directions_bike),
                  ),
                  title: Text('Ride on $dateStr'),
                  subtitle: Text(
                    'Distance: $distanceKm km • Avg Power: ${ride.avgPower.toStringAsFixed(0)}W',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ride.status == RideStatus.completed ? 'Done' : 'Rec',
                        style: TextStyle(
                          color: ride.status == RideStatus.completed ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
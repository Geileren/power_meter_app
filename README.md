# power_meter_app

A modern Flutter application designed to monitor, record, and visualize power meter data in real-time.

## Features

- **BLE Connectivity**: Seamlessly connect to power meter hardware using `flutter_blue_plus`.
- **Live Charts**: Visualize power consumption trends with interactive graphs powered by `fl_chart`.
- **Cross-Platform**: Built to run on Android, iOS, Web, and Desktop (Windows/Linux/macOS).
- **Permission Management**: Integrated handling for Bluetooth and Location requirements.

## Getting Started

1.  **Install Flutter**: Ensure you have the Flutter SDK installed on your machine.
2.  **Fetch Dependencies**:
    ```bash
    flutter pub get
    ```
3.  **Run the Application**:
    ```bash
    flutter run
    ```

## Todo
 - Persistant ride data (save on disk to handle crashes and poweroff)
 - Persistant settings data
 - GPS measurement
 - speed measurement/calculation
 - distance measurement/calculation
 - update dashboard with new datapoints
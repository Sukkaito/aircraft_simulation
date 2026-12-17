# AHRS Simulation System Context

## Project Overview
This project is an AHRS (Attitude and Heading Reference System) simulation application. It visualizes the attitude (pitch, roll) and heading (yaw) of an object (e.g., aircraft or drone) using a 3D graphical interface.

## System Flow
**Android (Sensor Data) -> phyphox_udp_bridge -> C++ Application (Qt)**

## Description
The application simulates an AHRS system by:
1.  Receiving sensor data (gyroscope, accelerometer, magnetometer).
2.  Calculating orientation angles (Roll, Pitch, Yaw).
3.  Visualizing the orientation in real-time using a 3D model.

## Goals & Features
-   **Sensor Simulation**: Simulate/Receive virtual sensor data.
-   **AHRS Algorithm**: Calculate Roll, Pitch, and Yaw using sensor fusion algorithms (e.g., Madgwick).
-   **Visualization**:
    -   Display Pitch, Roll, Yaw values using gauges or level indicators.
    -   3D visualization of the object's posture (e.g., rotating box or 3D aircraft model).
-   **Real-time Updates**: Configurable update frequency and data source (UDP, File).
-   **Manual Mode**: Manually input Roll/Pitch/Yaw values for testing.
-   **Controls**: Start/Stop simulation, Reset posture.
-   **(Optional)**: Save and replay sessions.

## Technology Stack
-   **Language**: C++17
-   **Framework**: Qt 6.10 (Qt Quick 3D)
-   **Build System**: CMake 3.16+
-   **Target OS**: Ubuntu (Development on Windows/Cross-platform)

## Project Structure
-   `src/`: C++ source code (Main logic, UDP receiver, AHRS algorithm).
-   `include/`: Header files.
-   `qml/`: Qt Quick/QML user interface and 3D scene.
-   `models/`: 3D assets (e.g., Airbus A310).
-   `scripts/`: Utility scripts (e.g., `udp_sensor_sender.py` for testing).
-   `docs/`: Documentation.

## Key Components
-   **SensorDataReceiver**: UDP listener for incoming IMU data.
-   **MadgwickAHRS**: Implementation of the Madgwick sensor fusion algorithm.
-   **Main.qml**: Main UI entry point and 3D visualization.

## Reference
-   Demo Video: [YouTube Link](https://youtu.be/_-bP_N9Xt38?si=3IHd1CTWgQBXMzfH)

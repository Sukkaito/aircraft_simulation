# Qt IMU Sensor Viewer - Project Structure

## 📁 Directory Organization

```
untitled/
├── build/                      # Build output (auto-generated)
├── docs/                       # Documentation
│   ├── MADGWICK_GUIDE.md      # Madgwick AHRS documentation
│   └── SENSOR_MODULE_README.md # Sensor module documentation
├── include/                    # C++ Header files
│   ├── madgwickahrs.h         # Madgwick AHRS filter class
│   └── sensordatareceiver.h   # UDP sensor data receiver class
├── models/                     # 3D model assets
│   └── Airbus_A310/
│       ├── Airbus_A310.qml
│       ├── maps/
│       └── meshes/
├── qml/                        # QML interface files
│   ├── Main.qml               # Main application window
│   └── SensorDisplay.qml      # Sensor data display component
├── scripts/                    # Utility scripts
│   └── udp_sensor_sender.py   # Test script for UDP sensor data
├── src/                        # C++ Source files
│   ├── madgwickahrs.cpp       # Madgwick AHRS implementation
│   ├── main.cpp               # Application entry point
│   └── sensordatareceiver.cpp # UDP receiver implementation
└── CMakeLists.txt             # CMake build configuration
```

## 🎯 Purpose of Each Directory

### `/src` - C++ Source Code
- Application logic and implementation
- Sensor data processing
- AHRS algorithm implementation

### `/include` - C++ Headers
- Class declarations
- API definitions
- Q_OBJECT macros for MOC processing

### `/qml` - QML User Interface
- Application UI definition
- 3D scene setup
- Data binding and visualization

### `/models` - 3D Assets
- Aircraft models
- Textures and materials
- Mesh files

### `/scripts` - Testing & Utilities
- UDP test data sender
- Helper scripts for development

### `/docs` - Documentation
- User guides
- API documentation
- Implementation notes

### `/build` - Build Artifacts
- Compiled binaries
- MOC-generated files
- CMake cache and build files
- **Note:** Auto-generated, not tracked in git

## 🔧 Build System

The project uses CMake with Qt6. Key features:

- **AUTOMOC**: Automatic Meta-Object Compiler processing
- **QML Module**: Integrated QML type registration
- **Resource System**: Embedded 3D models and assets

## 📝 File Naming Conventions

- **C++ Headers**: `lowercase.h`
- **C++ Sources**: `lowercase.cpp`
- **QML Files**: `PascalCase.qml`
- **Scripts**: `snake_case.py`
- **Docs**: `SCREAMING_SNAKE_CASE.md`

## 🚀 Getting Started

1. **Build the project:**
   ```bash
   cd build/Desktop_Qt_6_10_0_MinGW_64_bit-Debug
   cmake ../.. -G Ninja
   ninja
   ```

2. **Run test data sender:**
   ```bash
   python scripts/udp_sensor_sender.py
   ```

3. **Run the application:**
   - Launch from Qt Creator, or
   - Run the executable in `build/`

## 📚 Related Documentation

- [Madgwick AHRS Guide](docs/MADGWICK_GUIDE.md)
- [Sensor Module README](docs/SENSOR_MODULE_README.md)

## 🔗 Key Components

- **SensorDataReceiver**: UDP listener for IMU data
- **MadgwickAHRS**: Sensor fusion algorithm
- **Main.qml**: 3D visualization and UI
- **Airbus_A310**: 3D aircraft model

---

**Project Type:** Qt 6.10 Quick 3D Application  
**Language:** C++17 / QML  
**Build System:** CMake 3.16+

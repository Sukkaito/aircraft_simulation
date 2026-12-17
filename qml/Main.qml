import QtQuick
import QtQuick.Controls
import QtQuick3D
import QtQuick3D.Helpers
import "../models/Airbus_A310"
import SensorModule 1.0

Window {
    width: 1280
    height: 720
    visible: true
    title: qsTr("3D Model Viewer - IMU Control")

    // Sensor Data Receiver
    SensorDataReceiver {
        id: sensorReceiver
        port: 12345
        
        onGyroscopeChanged: {
            console.log("Gyroscope:", gyroscope)
            // Update Madgwick filter with new sensor data
            madgwick.update(gyroscope, accelerometer, magnetometer)
        }
        
        onIsExtrapolatingChanged: {
            console.log("Extrapolating status changed to:", isExtrapolating)
        }
        
        onExtrapolationDurationChanged: {
            console.log("Extrapolation duration:", extrapolationDuration, "ms")
        }
        
        Component.onCompleted: {
            startListening()
            console.log("Sensor receiver initialized on port", port)
        }
    }
    
    // Madgwick AHRS Filter
    MadgwickAHRS {
        id: madgwick
        
        Component.onCompleted: {
            reset()
            console.log("Madgwick filter initialized and reset")
        }
        
        onEulerAnglesChanged: {
            console.log("Roll:", roll.toFixed(2), "Pitch:", pitch.toFixed(2), "Yaw:", yaw.toFixed(2))
        }
    }
    
    Component.onCompleted: {
        sensorReceiver.setAhrs(madgwick)  // Connect AHRS for extrapolation
        console.log("AHRS connected to sensor receiver")
    }

    View3D {
        id: view3D
        anchors.fill: parent
        
        environment: SceneEnvironment {
            clearColor: "#222222"
            backgroundMode: SceneEnvironment.Color
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.High
        }

        // Camera - Rear view only
        PerspectiveCamera {
            id: camera
            property real zoomDistance: 500
            position: Qt.vector3d(0, 30, -zoomDistance)
            eulerRotation: Qt.vector3d(0, 180, 0)
        }
        
        // Mouse area for zoom
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            
            onWheel: function(wheel) {
                var delta = wheel.angleDelta.y / 120
                var zoomFactor = delta * 30
                camera.zoomDistance = Math.max(150, Math.min(1200, camera.zoomDistance - zoomFactor))
                camera.position.z = -camera.zoomDistance
            }
        }

        // Directional Light
        DirectionalLight {
            eulerRotation.x: -30
            eulerRotation.y: -70
            castsShadow: true
            brightness: 1
        }

        // Ambient Light
        DirectionalLight {
            eulerRotation.x: 30
            eulerRotation.y: 110
            brightness: 0.3
        }

        // Import your 3D model here
        Airbus_A310 {
            id: importedModel
            
            // Scale the model if needed
            scale: Qt.vector3d(10, 10, 10)
            
            // Control rotation using Madgwick calculated angles
            // AXIS MAPPING: Android Phone -> Aircraft
            // Phone flat (screen up): X=right, Y=forward(length), Z=up
            // Aircraft: X=right(roll), Y=up, Z=backward
            // 
            // Phone tilt up (lift by length) = Aircraft pitch up
            // Phone tilt right = Aircraft roll right
            // Phone rotate clockwise (looking at screen) = Aircraft yaw right
            eulerRotation: Qt.vector3d(
                -madgwick.roll,    // Aircraft pitch (X-rot) = negative phone roll (tilt phone forward/back)
                madgwick.yaw,      // Aircraft yaw (Y-rot) = phone yaw (rotate phone flat)
                madgwick.pitch     // Aircraft roll (Z-rot) = phone pitch (tilt phone left/right)
            )
            
            position: Qt.vector3d(0, 0, 0)
            
            // Ensure the pivot point is at the model's center
            pivot: Qt.vector3d(0, 0, 0)
            
            // Smooth transitions
            Behavior on eulerRotation {
                Vector3dAnimation {
                    duration: 100
                    easing.type: Easing.OutQuad
                }
            }
        }

        // Ground plane for reference
        Model {
            source: "#Rectangle"
            y: -100
            scale: Qt.vector3d(10, 10, 1)
            eulerRotation.x: -90
            materials: [
                PrincipledMaterial {
                    baseColor: "#444444"
                    metalness: 0.0
                    roughness: 0.9
                }
            ]
        }
    }

    // Attitude Indicator Panel
    AttitudeIndicator {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: 10
        
        roll: madgwick.pitch
        pitch: -madgwick.roll
        yaw: madgwick.yaw
    }
    
    // Sensor Data Panel - Using reusable component
    SensorDisplay {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 10
        
        sensorReceiver: sensorReceiver
        madgwick: madgwick
    }
}

import QtQuick
import QtQuick.Controls

// Reusable Sensor Data Display Panel Component
Rectangle {
    id: root
    
    // Properties to bind sensor data
    property var sensorReceiver
    property var madgwick
    
    // Explicit flag to force UI updates when signal changes
    property bool extrapolatingStatus: false
    property int extrapolationDurationMs: 0
    
    // Timer to keep extrapolating status visible for at least 500ms
    Timer {
        id: extrapolatingDebounceTimer
        interval: 500
        running: false
        onTriggered: {
            root.extrapolatingStatus = false
        }
    }
    
    onExtrapolatingStatusChanged: {
        if (extrapolatingStatus === true) {
            extrapolatingDebounceTimer.restart()
        } else {
            extrapolatingDebounceTimer.stop()
        }
    }
    
    onExtrapolationDurationMsChanged: {
        // Duration updates are handled automatically
    }
    
    onSensorReceiverChanged: {
        if (sensorReceiver) {
            root.extrapolatingStatus = sensorReceiver.isExtrapolating
            root.extrapolationDurationMs = sensorReceiver.extrapolationDuration
        }
    }
    
    // Connect to sensor receiver signals to update UI
    Connections {
        target: root.sensorReceiver
        onIsExtrapolatingChanged: {
            if (root.sensorReceiver.isExtrapolating) {
                root.extrapolatingStatus = true
            }
        }
        onExtrapolationDurationChanged: {
            root.extrapolationDurationMs = root.sensorReceiver.extrapolationDuration
        }
    }
    
    width: 350
    height: 600  // Fixed height for scrollable content
    color: "#CC333333"
    radius: 5
    
    ScrollView {
        anchors.fill: parent
        anchors.margins: 1
        contentWidth: availableWidth
        
        Column {
            id: sensorColumn
            width: parent.width
            spacing: 8
            padding: 10

            // Connection Status
            Row {
                spacing: 10
                Rectangle {
                    width: 12
                    height: 12
                    radius: 6
                    color: root.sensorReceiver?.isConnected ? "#4ECDC4" : "#FF6B6B"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: root.sensorReceiver?.isConnected ? 
                        "Connected " + root.sensorReceiver.ipAddress + ":" + root.sensorReceiver.port : 
                        "Disconnected"
                    color: "white"
                    font.bold: true
                    font.pixelSize: 14
                }
            }
            
            Rectangle { height: 1; width: parent.width; color: "#555555" }
            
            // UDP Configuration
            Text {
                text: "UDP Configuration"
                color: "#A8E6CF"
                font.bold: true
                font.pixelSize: 13
            }
            
            Row {
                spacing: 10
                width: parent.width
                
                Column {
                    spacing: 5
                    width: parent.width * 0.5
                    
                    Text {
                        text: "IP Address:"
                        color: "white"
                        font.pixelSize: 11
                    }
                    TextField {
                        id: ipField
                        width: parent.width
                        text: root.sensorReceiver?.ipAddress ?? "0.0.0.0"
                        enabled: !(root.sensorReceiver?.isConnected ?? false)
                        placeholderText: "0.0.0.0 (all)"
                        onEditingFinished: {
                            if (root.sensorReceiver) {
                                root.sensorReceiver.ipAddress = text
                            }
                        }
                    }
                }
                
                Column {
                    spacing: 5
                    width: parent.width * 0.4
                    
                    Text {
                        text: "Port:"
                        color: "white"
                        font.pixelSize: 11
                    }
                    TextField {
                        id: portField
                        width: parent.width
                        text: root.sensorReceiver?.port.toString() ?? "12345"
                        enabled: !(root.sensorReceiver?.isConnected ?? false)
                        validator: IntValidator { bottom: 1024; top: 65535 }
                        onEditingFinished: {
                            if (root.sensorReceiver) {
                                root.sensorReceiver.port = parseInt(text)
                            }
                        }
                    }
                }
            }
            
            Rectangle { height: 1; width: parent.width; color: "#555555" }

            // Gyroscope
            Text {
                text: "Gyroscope (rad/s)"
                color: "#FF6B6B"
                font.bold: true
                font.pixelSize: 13
            }
            Text {
                text: "  X: " + (root.sensorReceiver?.gyroscope.x ?? 0).toFixed(5) + 
                    "  Y: " + (root.sensorReceiver?.gyroscope.y ?? 0).toFixed(5) + 
                    "  Z: " + (root.sensorReceiver?.gyroscope.z ?? 0).toFixed(5)
                color: "white"
                font.pixelSize: 11
                font.family: "Courier New"
            }

            // Accelerometer
            Text {
                text: "Accelerometer (m/s²) - includes gravity"
                color: "#4ECDC4"
                font.bold: true
                font.pixelSize: 13
            }
            Text {
                text: "  X: " + (root.sensorReceiver?.accelerometer.x ?? 0).toFixed(3) + 
                    "  Y: " + (root.sensorReceiver?.accelerometer.y ?? 0).toFixed(3) + 
                    "  Z: " + (root.sensorReceiver?.accelerometer.z ?? 0).toFixed(3)
                color: "white"
                font.pixelSize: 11
                font.family: "Courier New"
            }
            Text {
                property real gForce: root.sensorReceiver ? 
                    Math.sqrt(
                        root.sensorReceiver.accelerometer.x * root.sensorReceiver.accelerometer.x +
                        root.sensorReceiver.accelerometer.y * root.sensorReceiver.accelerometer.y +
                        root.sensorReceiver.accelerometer.z * root.sensorReceiver.accelerometer.z
                    ) / 9.81 : 0
                
                property bool gForceWarning: gForce > 2.5 || gForce < 0.5 // < 0.5 means freefall or error
                
                text: "  G-Force: " + gForce.toFixed(2) + " g" + (gForceWarning ? " ⚠" : "")
                color: gForceWarning ? "#FFD93D" : "#A8E6CF"
                font.pixelSize: 11 // slightly larger
                font.bold: gForceWarning
                font.family: "Courier New"
            }
            
            Text {
                property real gForce: root.sensorReceiver ? 
                    Math.sqrt(
                        root.sensorReceiver.accelerometer.x * root.sensorReceiver.accelerometer.x +
                        root.sensorReceiver.accelerometer.y * root.sensorReceiver.accelerometer.y +
                        root.sensorReceiver.accelerometer.z * root.sensorReceiver.accelerometer.z
                    ) / 9.81 : 0
                    
                visible: gForce > 2.5
                text: "  ⚠ HIGH G-FORCE WARNING"
                color: "#FF0000"
                font.bold: true
                font.pixelSize: 12
                
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.2; duration: 100 }
                    NumberAnimation { to: 1.0; duration: 100 }
                }
            }

            // Magnetometer
            Text {
                text: "Magnetometer (µT)"
                color: "#95E1D3"
                font.bold: true
                font.pixelSize: 13
            }
            Text {
                text: "  X: " + (root.sensorReceiver?.magnetometer.x ?? 0).toFixed(2) + 
                    "  Y: " + (root.sensorReceiver?.magnetometer.y ?? 0).toFixed(2) + 
                    "  Z: " + (root.sensorReceiver?.magnetometer.z ?? 0).toFixed(2)
                color: "white"
                font.pixelSize: 11
                font.family: "Courier New"
            }
            
            Rectangle { height: 1; width: parent.width; color: "#555555" }
            
            // Jitter Buffer Status
            Text {
                text: "Jitter Buffer"
                color: "#FFB84D"
                font.bold: true
                font.pixelSize: 13
            }
            
            Row {
                spacing: 10
                
                Switch {
                    id: jitterBufferSwitch
                    checked: root.sensorReceiver?.jitterBufferEnabled ?? true
                    onToggled: {
                        if (root.sensorReceiver) {
                            root.sensorReceiver.jitterBufferEnabled = checked
                        }
                    }
                }
                
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    
                    Text {
                        text: jitterBufferSwitch.checked ? "Jitter Buffer: ON" : "Jitter Buffer: OFF"
                        color: jitterBufferSwitch.checked ? "#FFB84D" : "#888888"
                        font.pixelSize: 12
                        font.bold: true
                    }
                    Text {
                        text: jitterBufferSwitch.checked ? "Buffering packets for smoother motion" : "Processing packets immediately (lower latency)"
                        color: "lightgray"
                        font.pixelSize: 9
                        wrapMode: Text.WordWrap
                        width: 200
                    }
                }
            }
            
            Grid {
                columns: 2
                spacing: 10
                width: parent.width
                enabled: jitterBufferSwitch.checked
                opacity: enabled ? 1.0 : 0.5
                
                Text {
                    text: "Buffer Delay:"
                    color: "white"
                    font.pixelSize: 11
                }
                Row {
                    spacing: 5
                    TextField {
                        id: jitterDelayField
                        text: root.sensorReceiver?.jitterDelayMs ?? "100"
                        width: 60
                        height: 24
                        font.pixelSize: 11
                        validator: IntValidator { bottom: 0; top: 500 }
                        onEditingFinished: {
                            if (root.sensorReceiver) {
                                root.sensorReceiver.jitterDelayMs = parseInt(text)
                            }
                        }
                    }
                    Text {
                        text: "ms"
                        color: "white"
                        font.pixelSize: 11
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                
                Text {
                    text: "Buffered Packets:"
                    color: "white"
                    font.pixelSize: 11
                }
                Text {
                    text: (root.sensorReceiver?.bufferedPackets ?? 0).toString()
                    color: root.sensorReceiver?.bufferedPackets > 5 ? "#FFD93D" : "#4ECDC4"
                    font.pixelSize: 11
                    font.family: "Courier New"
                    font.bold: true
                }
            }
            
            Text {
                visible: jitterBufferSwitch.checked
                text: "  Smooths network jitter by delaying packet processing"
                color: "#999"
                font.pixelSize: 9
                font.italic: true
            }

            
            Rectangle { height: 1; width: parent.width; color: "#555555" }
            
            // Extrapolation Status
            Rectangle {
                width: parent.width
                height: extrapolationColumn.implicitHeight + 10
                color: root.extrapolatingStatus ? "#554400" : "transparent"
                radius: 3
                border.color: root.extrapolatingStatus ? "#FFD93D" : "transparent"
                border.width: 1
                
                Column {
                    id: extrapolationColumn
                    anchors.centerIn: parent
                    spacing: 3
                    width: parent.width - 10
                    
                    Row {
                        spacing: 10
                        Rectangle {
                            width: 10
                            height: 10
                            radius: 5
                            color: root.extrapolatingStatus ? "#FFD93D" : "#4ECDC4"
                            anchors.verticalCenter: parent.verticalCenter
                            
                            SequentialAnimation on opacity {
                                running: root.extrapolatingStatus
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.2; duration: 500 }
                                NumberAnimation { to: 1.0; duration: 500 }
                            }
                        }
                        
                        Text {
                            text: root.extrapolatingStatus ? 
                                "EXTRAPOLATING (" + root.extrapolationDurationMs + "ms)" :
                                "Connected - Live Data"
                            color: root.extrapolatingStatus ? "#FFD93D" : "#4ECDC4"
                            font.bold: true
                            font.pixelSize: 12
                        }
                    }
                    
                    Text {
                        visible: root.extrapolatingStatus
                        text: "  ⚠ Packet loss detected - using gyroscope dead-reckoning"
                        color: "#FFD93D"
                        font.pixelSize: 9
                        font.italic: true
                    }
                }
            }
            
            Rectangle { height: 1; width: parent.width; color: "#555555" }
            
            // UDP Statistics
            Text {
                text: "UDP Statistics"
                color: "#A8E6CF"
                font.bold: true
                font.pixelSize: 13
            }
            
            Grid {
                columns: 2
                columnSpacing: 15
                rowSpacing: 3
                width: parent.width
                
                Text { text: "Packets Received:"; color: "white"; font.pixelSize: 11 }
                Text {
                    text: (root.sensorReceiver?.packetsReceived ?? 0).toString()
                    color: "#4ECDC4"
                    font.pixelSize: 11
                    font.family: "Courier New"
                }
                
                Text { text: "Packets Dropped:"; color: "white"; font.pixelSize: 11 }
                Text {
                    text: (root.sensorReceiver?.packetsDropped ?? 0).toString()
                    color: root.sensorReceiver?.packetsDropped > 0 ? "#FF6B6B" : "white"
                    font.pixelSize: 11
                    font.family: "Courier New"
                }
                
                Text { text: "Out-of-Order:"; color: "white"; font.pixelSize: 11 }
                Text {
                    text: (root.sensorReceiver?.packetsOutOfOrder ?? 0).toString()
                    color: root.sensorReceiver?.packetsOutOfOrder > 0 ? "#FFD93D" : "white"
                    font.pixelSize: 11
                    font.family: "Courier New"
                }
            }
            
            Rectangle { height: 1; width: parent.width; color: "#555555" }
            
            // Madgwick Calculated Orientation
            Text {
                text: "Madgwick AHRS Output (°)"
                color: "#FFD93D"
                font.bold: true
                font.pixelSize: 14
            }
            Text {
                text: "  Roll: " + (root.madgwick?.roll ?? 0).toFixed(2) + 
                    "  Pitch: " + (root.madgwick?.pitch ?? 0).toFixed(2) + 
                    "  Yaw: " + (root.madgwick?.yaw ?? 0).toFixed(2)
                color: "#FFD93D"
                font.pixelSize: 12
                font.family: "Courier New"
            }
            
            Rectangle { height: 1; width: parent.width; color: "#555555" }
            
            // Filter Info
            Text {
                text: "Filter Configuration"
                color: "#A8E6CF"
                font.bold: true
                font.pixelSize: 13
            }
            Text {
                text: "  Beta: " + (root.madgwick?.beta ?? 0).toFixed(3) + " (Android optimized)" +
                    "\n  Sample Rate: " + (root.madgwick ? (1.0 / root.madgwick.samplePeriod).toFixed(0) : "0") + " Hz" +
                    "\n  Mode: " + (root.madgwick?.useMagnetometer ? "9-DOF (with magnetometer)" : "6-DOF (IMU-only)")
                color: "white"
                font.pixelSize: 11
                font.family: "Courier New"
            }
            
            // Magnetometer Toggle
            Row {
                spacing: 10
                anchors.horizontalCenter: parent.horizontalCenter
                
                Switch {
                    id: magSwitch
                    checked: root.madgwick?.useMagnetometer ?? true
                    onToggled: {
                        if (root.madgwick) {
                            root.madgwick.useMagnetometer = checked
                            root.madgwick.reset()
                        }
                    }
                }
                
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    
                    Text {
                        text: magSwitch.checked ? "Magnetometer: ON" : "Magnetometer: OFF"
                        color: magSwitch.checked ? "#FFD93D" : "#888888"
                        font.pixelSize: 12
                        font.bold: true
                    }
                    Text {
                        text: magSwitch.checked ? "Absolute heading (may drift to north)" : "No magnetic drift (yaw may drift)"
                        color: "lightgray"
                        font.pixelSize: 9
                        wrapMode: Text.WordWrap
                        width: 200
                    }
                }
            }
            
            // Dynamic Beta Toggle
            Row {
                spacing: 10
                anchors.horizontalCenter: parent.horizontalCenter
                
                Switch {
                    id: dynamicBetaSwitch
                    checked: root.madgwick?.enableDynamicBeta ?? false
                    onToggled: {
                        if (root.madgwick) {
                            root.madgwick.enableDynamicBeta = checked
                        }
                    }
                }
                
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    
                    Text {
                        text: dynamicBetaSwitch.checked ? "Dynamic Beta: ON" : "Dynamic Beta: OFF"
                        color: dynamicBetaSwitch.checked ? "#FFD93D" : "#888888"
                        font.pixelSize: 12
                        font.bold: true
                    }
                    Text {
                        text: dynamicBetaSwitch.checked ? "Adaptive gain based on motion" : "Fixed beta gain"
                        color: "lightgray"
                        font.pixelSize: 9
                        wrapMode: Text.WordWrap
                        width: 200
                    }
                }
            }
            
            // Dynamic Beta Settings (Visible only when enabled)
            Column {
                visible: dynamicBetaSwitch.checked
                width: parent.width
                spacing: 5
                
                Text {
                    text: "Dynamic Beta Settings"
                    color: "#FFD93D"
                    font.pixelSize: 11
                    font.bold: true
                }
                
                Grid {
                    columns: 2
                    spacing: 10
                    
                    // Threshold
                    Text { text: "Threshold (m/s²):"; color: "white"; font.pixelSize: 10; }
                    TextField {
                        text: (root.madgwick?.stationaryThreshold ?? 0.5).toFixed(2)
                        width: 60
                        height: 24
                        font.pixelSize: 11
                        onEditingFinished: { if (root.madgwick) root.madgwick.stationaryThreshold = parseFloat(text) }
                    }
                    
                    // Min Beta
                    Text { text: "Min Beta (Moving):"; color: "white"; font.pixelSize: 10; }
                    TextField {
                        text: (root.madgwick?.minBeta ?? 0.033).toFixed(3)
                        width: 60
                        height: 24
                        font.pixelSize: 11
                        onEditingFinished: { if (root.madgwick) root.madgwick.minBeta = parseFloat(text) }
                    }
                    
                    // Max Beta
                    Text { text: "Max Beta (Static):"; color: "white"; font.pixelSize: 10; }
                    TextField {
                        text: (root.madgwick?.maxBeta ?? 0.5).toFixed(3)
                        width: 60
                        height: 24
                        font.pixelSize: 11
                        onEditingFinished: { if (root.madgwick) root.madgwick.maxBeta = parseFloat(text) }
                    }
                }
            }
            
            // Status
            Text {
                id: statusText
                text: "Waiting for data..."
                color: "lightgray"
                font.pixelSize: 11
                wrapMode: Text.WordWrap
                width: parent.width
            }
            
            // Control Buttons
            Row {
                spacing: 8
                anchors.horizontalCenter: parent.horizontalCenter
                
                Button {
                    text: "Reset Filter"
                    font.pixelSize: 11
                    onClicked: {
                        if (root.madgwick) {
                            root.madgwick.reset()
                        }
                    }
                }
                
                Button {
                    text: root.sensorReceiver?.isConnected ? "Stop UDP" : "Start UDP"
                    font.pixelSize: 11
                    onClicked: {
                        if (root.sensorReceiver) {
                            if (root.sensorReceiver.isConnected) {
                                root.sensorReceiver.stopListening()
                            } else {
                                root.sensorReceiver.startListening()
                            }
                        }
                    }
                }
            }
        }  // Close Column
    }  // Close ScrollView
    
    // Connect to sensor receiver signals when assigned
    Connections {
        target: root.sensorReceiver
        
        function onDataReceived(message) {
            statusText.text = message
            statusText.color = "#4ECDC4"
        }
        
        function onErrorOccurred(error) {
            statusText.text = "Error: " + error
            statusText.color = "#FF6B6B"
        }
    }
}

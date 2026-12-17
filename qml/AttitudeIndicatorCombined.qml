import QtQuick
import QtQuick.Controls
import QtQuick.Effects

// Aircraft-style Attitude Indicator Panel - Combined Pitch/Roll
Rectangle {
    id: root
    
    // Input properties
    property real roll: 0      // -180 to 180 degrees
    property real pitch: 0     // -90 to 90 degrees
    property real yaw: 0       // 0 to 360 degrees
    
    width: 350
    height: 520
    color: "#1a1a1a"
    radius: 8
    border.color: "#444444"
    border.width: 2
    
    Column {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 15
        
        // Title
        Text {
            text: "ATTITUDE INDICATORS"
            font.pixelSize: 16
            font.bold: true
            font.family: "Arial"
            color: "#00ff00"
            anchors.horizontalCenter: parent.horizontalCenter
        }
        
        // Combined Pitch & Roll Attitude Indicator (Primary)
        Item {
            width: parent.width
            height: 220
            
            Rectangle {
                anchors.fill: parent
                color: "#0a0a0a"
                radius: 4
                border.color: "#333333"
                border.width: 1
            }
            
            Column {
                anchors.centerIn: parent
                spacing: 5
                
                Text {
                    text: "ATTITUDE INDICATOR (PRIMARY)"
                    font.pixelSize: 11
                    font.bold: true
                    color: "#FFD93D"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                // Main Attitude Display
                Item {
                    width: 180
                    height: 180
                    anchors.horizontalCenter: parent.horizontalCenter
                    
                    // Outer circle frame
                    Rectangle {
                        anchors.centerIn: parent
                        width: 180
                        height: 180
                        radius: 90
                        color: "transparent"
                        border.color: "#FFD93D"
                        border.width: 3
                    }
                    
                    // Bank angle markers (fixed)
                    Repeater {
                        model: [0, 10, 20, 30, 45, 60, 90, -10, -20, -30, -45, -60, -90]
                        Item {
                            property int angle: modelData
                            x: parent.width / 2
                            y: parent.height / 2
                            
                            Rectangle {
                                x: -1
                                y: -85
                                width: angle % 30 === 0 ? 3 : 2
                                height: angle % 30 === 0 ? 15 : 10
                                color: angle === 0 ? "#FFD93D" : (Math.abs(angle) === 30 || Math.abs(angle) === 60 ? "#FFD93D" : "#888888")
                                transform: Rotation {
                                    origin.x: 1
                                    origin.y: 85
                                    angle: modelData
                                }
                            }
                            
                            // Text labels for major angles
                            Text {
                                visible: Math.abs(angle) === 30 || Math.abs(angle) === 60
                                x: -10
                                y: -105
                                text: Math.abs(angle)
                                font.pixelSize: 9
                                font.bold: true
                                color: "#FFD93D"
                                transform: Rotation {
                                    origin.x: 11
                                    origin.y: 105
                                    angle: modelData
                                }
                            }
                        }
                    }
                    
                    // Clipping circle for horizon
                    Item {
                        anchors.centerIn: parent
                        width: 160
                        height: 160
                        clip: true
                        layer.enabled: true
                        
                        // Circular mask for clipping
                        Item {
                            id: attitudeMask
                            width: 160
                            height: 160
                            layer.enabled: true
                            visible: false
                            
                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                            }
                        }
                        
                        // Rotating horizon (pitch + roll combined)
                        Item {
                            id: attitudeContent
                            width: 400
                            height: 1200
                            x: parent.width / 2 - width / 2
                            y: parent.height / 2 - height / 2
                            layer.enabled: true
                            visible: false
                            
                            // Sky
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width
                                height: parent.height / 2
                                y: 0
                                color: "#2b5a8f"
                            }
                            
                            // Ground
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width
                                height: parent.height / 2
                                y: parent.height / 2
                                color: "#4a3829"
                            }
                            
                            // Horizon line
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width
                                height: 4
                                y: parent.height / 2 - 2
                                color: "#ffffff"
                            }
                            
                            // Pitch ladder lines
                            Repeater {
                                model: 37  // -90 to +90 in 5 degree steps
                                Item {
                                    property int pitchAngle: (index - 18) * 5
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: parent.height / 2 - pitchAngle * 5.5
                                    width: parent.width
                                    
                                    // Line
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: pitchAngle === 0 ? 200 : (Math.abs(pitchAngle) % 10 === 0 ? 80 : 50)
                                        height: pitchAngle === 0 ? 3 : 2
                                        color: pitchAngle === 0 ? "#ffffff" : (pitchAngle > 0 ? "#aaaaaa" : "#888888")
                                    }
                                    
                                    // Left number
                                    Text {
                                        visible: pitchAngle !== 0 && Math.abs(pitchAngle) % 10 === 0
                                        anchors.right: parent.horizontalCenter
                                        anchors.rightMargin: Math.abs(pitchAngle) % 10 === 0 ? 45 : 30
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: Math.abs(pitchAngle)
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: pitchAngle > 0 ? "#ffffff" : "#aaaaaa"
                                        font.family: "Courier New"
                                        rotation: -root.roll  // Counter-rotate text
                                    }
                                    
                                    // Right number
                                    Text {
                                        visible: pitchAngle !== 0 && Math.abs(pitchAngle) % 10 === 0
                                        anchors.left: parent.horizontalCenter
                                        anchors.leftMargin: Math.abs(pitchAngle) % 10 === 0 ? 45 : 30
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: Math.abs(pitchAngle)
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: pitchAngle > 0 ? "#ffffff" : "#aaaaaa"
                                        font.family: "Courier New"
                                        rotation: -root.roll  // Counter-rotate text
                                    }
                                }
                            }
                        }
                        
                        // MultiEffect to apply circular mask
                        MultiEffect {
                            anchors.centerIn: parent
                            width: attitudeContent.width
                            height: attitudeContent.height
                            source: attitudeContent
                            maskEnabled: true
                            maskSource: attitudeMask
                            
                            transform: [
                                Translate { y: -root.pitch * 5.5 },
                                Rotation { 
                                    origin.x: attitudeContent.width / 2
                                    origin.y: attitudeContent.height / 2
                                    angle: root.roll
                                }
                            ]
                            
                            Behavior on rotation {
                                RotationAnimation {
                                    duration: 100
                                    direction: RotationAnimation.Shortest
                                    easing.type: Easing.OutQuad
                                }
                            }
                        }
                        
                        // Outer circle frame and border
                        Rectangle {
                            anchors.centerIn: parent
                            width: 160
                            height: 160
                            radius: width / 2
                            color: "transparent"
                            border.color: "#555555"
                            border.width: 1
                        }
                    }
                    
                    // Fixed aircraft reference (center - does not move/rotate)
                    Item {
                        anchors.centerIn: parent
                        width: 120
                        height: 40
                        z: 10
                        
                        // Left wing
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.horizontalCenter
                            anchors.rightMargin: 5
                            width: 50
                            height: 4
                            color: "#FFD93D"
                            
                            Rectangle {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 4
                                height: 15
                                color: "#FFD93D"
                            }
                        }
                        
                        // Right wing
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.horizontalCenter
                            anchors.leftMargin: 5
                            width: 50
                            height: 4
                            color: "#FFD93D"
                            
                            Rectangle {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: 4
                                height: 15
                                color: "#FFD93D"
                            }
                        }
                        
                        // Center dot
                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: "#FFD93D"
                            border.color: "#000000"
                            border.width: 1
                        }
                    }
                    
                    // Top center triangle (roll indicator)
                    Canvas {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 5
                        width: 14
                        height: 12
                        z: 5
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.fillStyle = "#FF6B6B"
                            ctx.beginPath()
                            ctx.moveTo(7, 12)
                            ctx.lineTo(0, 0)
                            ctx.lineTo(14, 0)
                            ctx.closePath()
                            ctx.fill()
                        }
                    }
                    
                    // Digital readouts
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        spacing: 5
                        
                        Rectangle {
                            width: 55
                            height: 18
                            color: "#000000"
                            border.color: "#4ECDC4"
                            border.width: 1
                            radius: 2
                            
                            Text {
                                anchors.centerIn: parent
                                text: "P:" + root.pitch.toFixed(1) + "°"
                                font.pixelSize: 9
                                font.family: "Courier New"
                                font.bold: true
                                color: "#4ECDC4"
                            }
                        }
                        
                        Rectangle {
                            width: 55
                            height: 18
                            color: "#000000"
                            border.color: "#FF6B6B"
                            border.width: 1
                            radius: 2
                            
                            Text {
                                anchors.centerIn: parent
                                text: "R:" + root.roll.toFixed(1) + "°"
                                font.pixelSize: 9
                                font.family: "Courier New"
                                font.bold: true
                                color: "#FF6B6B"
                            }
                        }
                    }
                }
            }
        }
        
        // Roll Indicator (Bank/Roll Dial - Backup)
        Item {
            width: parent.width
            height: 140
            
            Rectangle {
                anchors.fill: parent
                color: "#0a0a0a"
                radius: 4
                border.color: "#333333"
                border.width: 1
            }
            
            Column {
                anchors.centerIn: parent
                spacing: 5
                
                Text {
                    text: "ROLL (BANK) - BACKUP"
                    font.pixelSize: 11
                    font.bold: true
                    color: "#FF6B6B"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                // Roll Dial
                Item {
                    width: 120
                    height: 120
                    anchors.horizontalCenter: parent.horizontalCenter
                    
                    // Background circle
                    Rectangle {
                        anchors.centerIn: parent
                        width: 110
                        height: 110
                        radius: 55
                        color: "#1a1a1a"
                        border.color: "#FF6B6B"
                        border.width: 2
                    }
                    
                    // Degree markers
                    Repeater {
                        model: 36 // Every 10 degrees
                        Rectangle {
                            x: parent.width / 2 - 1
                            y: 5
                            width: 2
                            height: index % 9 === 0 ? 12 : (index % 3 === 0 ? 8 : 5)
                            color: index % 9 === 0 ? "#FF6B6B" : "#666666"
                            transform: Rotation {
                                origin.x: 1
                                origin.y: parent.height / 2 - 5
                                angle: index * 10
                            }
                        }
                    }
                    
                    // Center dot
                    Rectangle {
                        anchors.centerIn: parent
                        width: 8
                        height: 8
                        radius: 4
                        color: "#FF6B6B"
                    }
                    
                    // Needle (aircraft symbol)
                    Rectangle {
                        x: parent.width / 2 - 2
                        y: parent.height / 2 - 40
                        width: 4
                        height: 35
                        color: "#ffffff"
                        radius: 2
                        
                        transform: Rotation {
                            origin.x: 2
                            origin.y: 40
                            angle: root.roll
                        }
                        
                        // Arrow tip
                        Canvas {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: -8
                            width: 12
                            height: 10
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.fillStyle = "#ffffff"
                                ctx.beginPath()
                                ctx.moveTo(6, 0)
                                ctx.lineTo(0, 10)
        ctx.lineTo(12, 10)
                                ctx.closePath()
                                ctx.fill()
                            }
                        }
                    }
                    
                    // Digital readout
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 5
                        width: 60
                        height: 20
                        color: "#000000"
                        border.color: "#FF6B6B"
                        border.width: 1
                        radius: 2
                        
                        Text {
                            anchors.centerIn: parent
                            text: root.roll.toFixed(1) + "°"
                            font.pixelSize: 11
                            font.family: "Courier New"
                            font.bold: true
                            color: "#FF6B6B"
                        }
                    }
                }
            }
        }
        
        // Yaw Indicator (Compass/Heading)
        Item {
            width: parent.width
            height: 100
            
            Rectangle {
                anchors.fill: parent
                color: "#0a0a0a"
                radius: 4
                border.color: "#333333"
                border.width: 1
            }
            
            Column {
                anchors.centerIn: parent
                spacing: 5
                
                Text {
                    text: "YAW (HEADING)"
                    font.pixelSize: 11
                    font.bold: true
                    color: "#95E1D3"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                // Compass Display
                Item {
                    width: 200
                    height: 70
                    anchors.horizontalCenter: parent.horizontalCenter
                    
                    // Compass tape background
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: 50
                        color: "#0d1117"
                        border.color: "#95E1D3"
                        border.width: 2
                        radius: 3
                        clip: true
                        
                        // Moving compass tape
                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            height: parent.height
                            width: 3600 // 10 pixels per degree * 360
                            x: parent.width / 2 - (root.yaw % 360) * 10 - 10
                            
                            Repeater {
                                model: 72 // Every 5 degrees
                                Item {
                                    property int heading: (index * 5) % 360
                                    x: index * 50
                                    height: parent.height
                                    
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.top: parent.top
                                        width: heading % 30 === 0 ? 2 : 1
                                        height: heading % 30 === 0 ? 12 : 8
                                        color: heading % 30 === 0 ? "#95E1D3" : "#666666"
                                    }
                                    
                                    Text {
                                        visible: heading % 30 === 0
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.top: parent.top
                                        anchors.topMargin: 15
                                        text: heading === 0 ? "N" : 
                                              heading === 90 ? "E" : 
                                              heading === 180 ? "S" : 
                                              heading === 270 ? "W" : heading
                                        font.pixelSize: 9
                                        font.bold: heading % 90 === 0
                                        color: heading % 90 === 0 ? "#95E1D3" : "#888888"
                                        font.family: "Courier New"
                                    }
                                }
                            }
                        }
                        
                        // Center reference marker (triangle pointing down)
                        Canvas {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: -6
                            width: 12
                            height: 8
                            z: 10
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.fillStyle = "#FFD93D"
                                ctx.beginPath()
                                ctx.moveTo(6, 8)
                                ctx.lineTo(0, 0)
                                ctx.lineTo(12, 0)
                                ctx.closePath()
                                ctx.fill()
                            }
                        }
                    }
                    
                    // Digital readout
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: 65
                        height: 18
                        color: "#000000"
                        border.color: "#95E1D3"
                        border.width: 1
                        radius: 2
                        
                        Text {
                            anchors.centerIn: parent
                            text: ((root.yaw % 360 + 360) % 360).toFixed(1) + "°"
                            font.pixelSize: 10
                            font.family: "Courier New"
                            font.bold: true
                            color: "#95E1D3"
                        }
                    }
                }
            }
        }
    }
}

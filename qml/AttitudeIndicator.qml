import QtQuick
import QtQuick.Controls

// Aircraft-style Attitude Indicator Panel
Rectangle {
    id: root
    
    // Input properties
    property real roll: 0      // -180 to 180 degrees
    property real pitch: 0     // -90 to 90 degrees
    property real yaw: 0       // 0 to 360 degrees

    // Warning thresholds constants
    readonly property int roll_upper: 35
    readonly property int pitch_upper: 20
    readonly property int pitch_lower: -15
    
    // Warning thresholds
    readonly property bool rollWarning: Math.abs(roll) > roll_upper
    readonly property bool pitchWarning: pitch > pitch_upper || pitch < pitch_lower
    
    // Debug - log when pitch changes
    onPitchChanged: {
        console.log("AttitudeIndicator - Pitch changed to:", pitch.toFixed(2))
    }
    
    width: 350
    height: 510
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
        
        // Roll Indicator (Bank/Roll Dial)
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
                    text: "ROLL (BANK)"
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
                        border.color: root.rollWarning ? "#FF0000" : "#FF6B6B"
                        border.width: root.rollWarning ? 4 : 2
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
        
        // Pitch Indicator (Horizontal Bar with Ladder)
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
                    text: "PITCH (ELEVATION)"
                    font.pixelSize: 11
                    font.bold: true
                    color: "#4ECDC4"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                // Pitch Ladder Display
                Item {
                    width: 200
                    height: 100
                    anchors.horizontalCenter: parent.horizontalCenter
                    clip: true
                    
                    Rectangle {
                        anchors.fill: parent
                        color: "#0d1117"
                        border.color: "#4ECDC4"
                        border.width: 2
                        radius: 3
                    }
                    
                    // Sky (blue) and ground (brown) background
                    Item {
                        x: 0
                        width: parent.width
                        height: 1000  // Increased from 400 for more range
                        y: parent.height / 2 - height / 2 - root.pitch * 5 // Center it, then offset by pitch
                        
                        Behavior on y {
                            NumberAnimation {
                                duration: 50
                                easing.type: Easing.OutQuad
                            }
                        }
                        
                        Rectangle {
                            width: parent.width
                            height: 500  // Increased sky height
                            y: 0
                            color: "#1e3a5f"
                        }
                        Rectangle {
                            width: parent.width
                            height: 500  // Increased ground height
                            y: 500
                            color: "#3d2817"
                        }
                        
                        // Horizon line
                        Rectangle {
                            width: parent.width
                            height: 3
                            y: 499
                            color: "#ffffff"
                        }
                        
                        // Pitch ladder lines
                        Repeater {
                            model: 37 // -90 to +90 in 5 degree increments
                            Item {
                                property int pitchAngle: (index - 18) * 5
                                y: 500 - pitchAngle * 5  // Match the 5 pixels per degree scale
                                width: parent.width
                                
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: pitchAngle === 0 ? parent.width : 60
                                    height: pitchAngle === 0 ? 2 : 1
                                    color: pitchAngle === 0 ? "#ffffff" : (root.pitchWarning ? "#FF0000" : "#888888")
                                }
                                
                                Text {
                                    visible: pitchAngle !== 0
                                    anchors.right: parent.left
                                    anchors.rightMargin: parent.width / 2 - 35
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Math.abs(pitchAngle)
                                    font.pixelSize: 9
                                    color: "#888888"
                                    font.family: "Courier New"
                                }
                                
                                Text {
                                    visible: pitchAngle !== 0
                                    anchors.left: parent.right
                                    anchors.leftMargin: -parent.width / 2 + 35
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Math.abs(pitchAngle)
                                    font.pixelSize: 9
                                    color: "#888888"
                                    font.family: "Courier New"
                                }
                            }
                        }
                    }
                    
                    // Fixed aircraft reference (center wings)
                    Item {
                        anchors.centerIn: parent
                        width: parent.width
                        height: 20
                        
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 30
                            width: 50
                            height: 3
                            color: "#FFD93D"
                        }
                        
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 30
                            width: 50
                            height: 3
                            color: "#FFD93D"
                        }
                        
                        Rectangle {
                            anchors.centerIn: parent
                            width: 6
                            height: 6
                            radius: 3
                            color: "#FFD93D"
                        }
                    }
                    
                    // Digital readout
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        width: 60
                        height: 18
                        color: "#000000"
                        border.color: "#4ECDC4"
                        border.width: 1
                        radius: 2
                        
                        Text {
                            anchors.centerIn: parent
                            text: root.pitch.toFixed(1) + "°"
                            font.pixelSize: 10
                            font.family: "Courier New"
                            font.bold: true
                            color: "#4ECDC4"
                        }
                    }
                }
            }
        }
        
        // Yaw Indicator (Compass/Heading)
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
                    text: "YAW (HEADING)"
                    font.pixelSize: 11
                    font.bold: true
                    color: "#95E1D3"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                // Compass Display
                Item {
                    width: 200
                    height: 100
                    anchors.horizontalCenter: parent.horizontalCenter
                    
                    // Compass tape background
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: 60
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
                                        height: heading % 30 === 0 ? 15 : 10
                                        color: heading % 30 === 0 ? "#95E1D3" : "#666666"
                                    }
                                    
                                    Text {
                                        visible: heading % 30 === 0
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.top: parent.top
                                        anchors.topMargin: 18
                                        text: heading === 0 ? "N" : 
                                              heading === 90 ? "E" : 
                                              heading === 180 ? "S" : 
                                              heading === 270 ? "W" : heading
                                        font.pixelSize: 10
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
                            anchors.topMargin: -8
                            width: 14
                            height: 10
                            z: 10
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.fillStyle = "#FFD93D"
                                ctx.beginPath()
                                ctx.moveTo(7, 10)
                                ctx.lineTo(0, 0)
                                ctx.lineTo(14, 0)
                                ctx.closePath()
                                ctx.fill()
                            }
                        }
                    }
                    
                    // Digital readout
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: 70
                        height: 24
                        color: "#000000"
                        border.color: "#95E1D3"
                        border.width: 1
                        radius: 2
                        
                        Text {
                            anchors.centerIn: parent
                            text: ((root.yaw % 360 + 360) % 360).toFixed(1) + "°"
                            font.pixelSize: 12
                            font.family: "Courier New"
                            font.bold: true
                            color: "#95E1D3"
                        }
                    }
                }
            }
        }
    
        // Master Warning Overlay
        Rectangle {
            anchors.centerIn: parent
            width: 200
            height: 60
            color: "#CC000000"
            border.color: "#FF0000"
            border.width: 3
            radius: 10
            visible: root.rollWarning || root.pitchWarning
            
            Column {
                anchors.centerIn: parent
                spacing: 2
                
                Text {
                    text: "⚠ WARNING"
                    color: "#FF0000"
                    font.bold: true
                    font.pixelSize: 20
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                Text {
                    text: (root.rollWarning ? "BANK ANGLE " : "") + (root.pitchWarning ? "PITCH LIMIT" : "")
                    color: "white"
                    font.bold: true
                    font.pixelSize: 12
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
            
            SequentialAnimation on opacity {
                running: parent.visible
                loops: Animation.Infinite
                NumberAnimation { to: 0.2; duration: 200 }
                NumberAnimation { to: 1.0; duration: 200 }
            }
        }
    }
}

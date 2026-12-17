#include "sensordatareceiver.h"
#include "madgwickahrs.h"
#include <QDebug>
#include <QJsonParseError>
#include <QDateTime>
#include <algorithm>

SensorDataReceiver::SensorDataReceiver(QObject *parent)
    : QObject(parent)
    , m_udpSocket(nullptr)
    , m_gyroscope(0, 0, 0)
    , m_accelerometer(0, 0, 0)
    , m_magnetometer(0, 0, 0)
    , m_isConnected(false)
    , m_port(12345) // Default port
    , m_ipAddress("0.0.0.0") // Bind to all interfaces by default
    , m_lastSequenceId(0)
    , m_packetsReceived(0)
    , m_packetsDropped(0)
    , m_packetsOutOfOrder(0)
    , m_ahrs(nullptr)
    , m_extrapolationTimer(nullptr)
    , m_extrapolationMaxDuration(500) // milliseconds
    , m_isExtrapolating(false)
    , m_extrapolationDuration(0)
    , m_jitterProcessTimer(nullptr)
    , m_jitterBufferEnabled(true) // enabled by default
    , m_jitterDelayMs(100) // milliseconds - default 100ms buffer
    , m_bufferedPackets(0)
{
    // Initialize extrapolation timer
    m_extrapolationTimer = new QTimer(this);
    connect(m_extrapolationTimer, &QTimer::timeout,
            this, &SensorDataReceiver::onExtrapolationTick);
    
    // Initialize jitter buffer processing timer (check every 10ms)
    m_jitterProcessTimer = new QTimer(this);
    connect(m_jitterProcessTimer, &QTimer::timeout,
            this, &SensorDataReceiver::processJitterBuffer);
    m_jitterProcessTimer->start(10); // 100Hz processing rate
}

SensorDataReceiver::~SensorDataReceiver()
{
    stopListening();
}

void SensorDataReceiver::setPort(int port)
{
    if (m_port != port) {
        m_port = port;
        emit portChanged();
        
        // If already listening, restart with new port
        if (m_isConnected) {
            stopListening();
            startListening();
        }
    }
}

void SensorDataReceiver::setIpAddress(const QString &ipAddress)
{
    if (m_ipAddress != ipAddress) {
        m_ipAddress = ipAddress;
        emit ipAddressChanged();
        
        // If already listening, restart with new IP
        if (m_isConnected) {
            stopListening();
            startListening();
        }
    }
}

void SensorDataReceiver::setAhrs(MadgwickAHRS *ahrs)
{
    m_ahrs = ahrs;
    qDebug() << "setAhrs() called with AHRS pointer:" << (m_ahrs ? "VALID" : "NULL");
}

void SensorDataReceiver::setJitterDelayMs(quint32 delayMs)
{
    if (m_jitterDelayMs != delayMs) {
        m_jitterDelayMs = delayMs;
        emit jitterDelayMsChanged();
        qDebug() << "Jitter buffer delay set to" << m_jitterDelayMs << "ms";
    }
}

void SensorDataReceiver::setJitterBufferEnabled(bool enabled)
{
    if (m_jitterBufferEnabled != enabled) {
        m_jitterBufferEnabled = enabled;
        if (enabled) {
            qDebug() << "Jitter buffer ENABLED";
        } else {
            qDebug() << "Jitter buffer DISABLED - processing buffered packets immediately";
            // Process any remaining packets immediately
            processJitterBuffer();
        }
        emit jitterBufferEnabledChanged();
    }
}

void SensorDataReceiver::startListening()
{
    if (m_udpSocket) {
        qWarning() << "UDP socket already listening";
        return;
    }

    m_udpSocket = new QUdpSocket(this);
    
    // Determine which address to bind to
    QHostAddress bindAddress;
    if (m_ipAddress == "0.0.0.0" || m_ipAddress.isEmpty()) {
        bindAddress = QHostAddress::Any;
    } else {
        bindAddress = QHostAddress(m_ipAddress);
    }
    
    if (m_udpSocket->bind(bindAddress, m_port)) {
        connect(m_udpSocket, &QUdpSocket::readyRead,
                this, &SensorDataReceiver::processPendingDatagrams);
        
        m_isConnected = true;
        emit isConnectedChanged();
        
        qDebug() << "UDP sensor receiver started on" << bindAddress.toString() << "port" << m_port;
        emit dataReceived(QString("Listening on %1:%2").arg(bindAddress.toString()).arg(m_port));
    } else {
        QString error = QString("Failed to bind to %1:%2 - %3")
                            .arg(bindAddress.toString())
                            .arg(m_port)
                            .arg(m_udpSocket->errorString());
        qWarning() << error;
        emit errorOccurred(error);
        
        delete m_udpSocket;
        m_udpSocket = nullptr;
    }
}

void SensorDataReceiver::stopListening()
{
    if (m_udpSocket) {
        m_udpSocket->close();
        delete m_udpSocket;
        m_udpSocket = nullptr;
        
        m_isConnected = false;
        emit isConnectedChanged();
        
        qDebug() << "UDP sensor receiver stopped";
        emit dataReceived("Stopped listening");
    }
}

void SensorDataReceiver::processPendingDatagrams()
{
    while (m_udpSocket->hasPendingDatagrams()) {
        QByteArray datagram;
        datagram.resize(int(m_udpSocket->pendingDatagramSize()));
        
        QHostAddress sender;
        quint16 senderPort;
        
        m_udpSocket->readDatagram(datagram.data(), datagram.size(),
                                  &sender, &senderPort);
        
        qDebug() << "Received datagram from" << sender.toString() 
                 << ":" << senderPort << "Size:" << datagram.size();
        
        if (!m_jitterBufferEnabled) {
            // Jitter buffer disabled - process immediately
            parseSensorData(datagram);
        } else {
            // Jitter buffer enabled - buffer the packet
            
            // Extract sequence_id for sorting
            QJsonParseError parseError;
            QJsonDocument doc = QJsonDocument::fromJson(datagram, &parseError);
            quint32 seqId = 0;
            
            if (parseError.error == QJsonParseError::NoError && doc.isObject()) {
                QJsonObject obj = doc.object();
                if (obj.contains("sequence_id")) {
                    seqId = obj["sequence_id"].toVariant().toUInt();
                }
            }
            
            // Add to jitter buffer with arrival timestamp
            BufferedPacket packet;
            packet.data = datagram;
            packet.arrivalTime = QDateTime::currentMSecsSinceEpoch();
            packet.sequenceId = seqId;
            
            m_jitterBuffer.append(packet);
            m_bufferedPackets = m_jitterBuffer.size();
            emit bufferedPacketsChanged();
            
            qDebug() << "Buffered packet seq:" << seqId << "Buffer size:" << m_bufferedPackets;
        }
    }
}

quint32 SensorDataReceiver::calculateCRC32(const QByteArray &data)
{
    // Qt doesn't have built-in CRC32, so we'll use a simple implementation
    // This matches Python's binascii.crc32
    quint32 crc = 0xFFFFFFFF;
    
    for (int i = 0; i < data.size(); ++i) {
        quint8 byte = static_cast<quint8>(data[i]);
        crc ^= byte;
        for (int j = 0; j < 8; ++j) {
            if (crc & 1) {
                crc = (crc >> 1) ^ 0xEDB88320;
            } else {
                crc >>= 1;
            }
        }
    }
    
    return crc ^ 0xFFFFFFFF;
}

void SensorDataReceiver::parseSensorData(const QByteArray &data)
{
    // Try to parse as JSON
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(data, &parseError);
    
    if (parseError.error != QJsonParseError::NoError) {
        qWarning() << "JSON parse error:" << parseError.errorString();
        emit errorOccurred("Invalid JSON format: " + parseError.errorString());
        return;
    }
    
    if (!doc.isObject()) {
        qWarning() << "JSON is not an object";
        emit errorOccurred("JSON root must be an object");
        return;
    }
    
    QJsonObject obj = doc.object();
    qInfo() << "Seq: " << obj["sequence_id"] << "Checksum: " << obj["checksum"];

    
    // === PROTOCOL VALIDATION ===
    
    // 1. Check for required protocol fields
    if (!obj.contains("sequence_id") || !obj.contains("timestamp_us") || !obj.contains("checksum")) {
        qWarning() << "Missing protocol fields (sequence_id, timestamp_us, or checksum)";
        emit errorOccurred("Invalid packet: missing protocol metadata");
        return;
    }
    
    quint32 receivedSeqId = obj["sequence_id"].toVariant().toUInt();
    quint64 timestampUs = obj["timestamp_us"].toVariant().toULongLong();
    quint32 receivedChecksum = obj["checksum"].toVariant().toUInt();
    
    // 2. Verify checksum
    // Instead of using JSON (which has formatting differences), use simple string concatenation
    // Format: "gx,gy,gz,ax,ay,az,mx,my,mz" with 10 decimal places
    QString checksumStr;
    
    if (obj.contains("gyroscope")) {
        QJsonObject gyro = obj["gyroscope"].toObject();
        checksumStr += gyro["x"].toString() + ",";
        checksumStr += gyro["y"].toString() + ",";
        checksumStr += gyro["z"].toString() + ",";
    }
    
    if (obj.contains("accelerometer")) {
        QJsonObject accel = obj["accelerometer"].toObject();
        checksumStr += accel["x"].toString() + ",";
        checksumStr += accel["y"].toString() + ",";
        checksumStr += accel["z"].toString() + ",";
    }
    
    if (obj.contains("magnetometer")) {
        QJsonObject mag = obj["magnetometer"].toObject();
        checksumStr += mag["x"].toString() + ",";
        checksumStr += mag["y"].toString() + ",";
        checksumStr += mag["z"].toString();
    }
    
    QByteArray checksumBytes = checksumStr.toUtf8();
    qInfo() << "Checksum string (C++):" << checksumStr;
    quint32 calculatedChecksum = calculateCRC32(checksumBytes);
    
    if (calculatedChecksum != receivedChecksum) {
        qWarning() << "Checksum mismatch! Expected:" << receivedChecksum << "Got:" << calculatedChecksum;
        // TEMPORARILY DISABLED for debugging
        emit errorOccurred(QString("Checksum validation failed (expected: %1, got: %2)")
                           .arg(receivedChecksum).arg(calculatedChecksum));
        return;
    }
    
    // 3. Sequence tracking
    if (m_packetsReceived > 0) {  // Skip validation for first packet
        if (receivedSeqId < m_lastSequenceId) {
            // Out-of-order (late arrival)
            m_packetsOutOfOrder++;
            emit packetsOutOfOrderChanged();
            qWarning() << "Out-of-order packet: received seq" << receivedSeqId 
                       << "but last was" << m_lastSequenceId << "(discarding)";
            return;
        } else if (receivedSeqId == m_lastSequenceId) {
            // Duplicate
            qWarning() << "Duplicate packet: seq" << receivedSeqId << "(discarding)";
            return;
        } else if (receivedSeqId > m_lastSequenceId + 1) {
            // Packet loss detected
            quint32 lostPackets = receivedSeqId - m_lastSequenceId - 1;
            m_packetsDropped += lostPackets;
            emit packetsDroppedChanged();
            qWarning() << "Packet loss detected: expected seq" << (m_lastSequenceId + 1)
                       << "but got" << receivedSeqId << "(" << lostPackets << "packets lost)";
            
            // Start extrapolation if AHRS is available
            qDebug() << "Checking extrapolation conditions - m_ahrs:" << (m_ahrs ? "VALID" : "NULL") 
                     << "timer active:" << m_extrapolationTimer->isActive();
            if (m_ahrs && !m_extrapolationTimer->isActive()) {
                m_lastPacketTimer.start();
                m_isExtrapolating = true;
                m_extrapolationDuration = 0;
                emit isExtrapolatingChanged();
                m_extrapolationTimer->start(16); // ~60Hz extrapolation updates
                qDebug() << "Extrapolation started due to packet loss";
            }
        }
    } else {
        // First packet
        m_lastPacketTimer.start();
    }
    
    m_lastSequenceId = receivedSeqId;
    m_packetsReceived++;
    emit packetsReceivedChanged();
    
    // Stop extrapolation on valid packet receipt
    if (m_extrapolationTimer->isActive()) {
        m_extrapolationTimer->stop();
        m_isExtrapolating = false;
        m_extrapolationDuration = 0;
        emit isExtrapolatingChanged();
        emit extrapolationDurationChanged();
        emit connectionRestored();
        qDebug() << "Extrapolation stopped - connection restored";
    }
    m_lastPacketTimer.restart();
    
    // === SENSOR DATA PARSING ===
    
    // Parse gyroscope data
    if (obj.contains("gyroscope")) {
        QJsonObject gyro = obj["gyroscope"].toObject();
        QVector3D newGyro(
            gyro["x"].toVariant().toDouble(),
            gyro["y"].toVariant().toDouble(),
            gyro["z"].toVariant().toDouble()
        );
        
        // Validate gyroscope range: ±35 rad/s (±2000°/s)
        const float MAX_GYRO = 35.0f;
        if (qAbs(newGyro.x()) > MAX_GYRO || qAbs(newGyro.y()) > MAX_GYRO || qAbs(newGyro.z()) > MAX_GYRO) {
            qWarning() << "Gyroscope out of range:" << newGyro << "(max ±" << MAX_GYRO << "rad/s)";
            emit errorOccurred("Gyroscope value out of realistic range");
            return;
        }
        
        m_gyroscope = newGyro;
        emit gyroscopeChanged();
        qDebug() << "Gyroscope:" << m_gyroscope;
    }
    
    // Parse accelerometer data
    if (obj.contains("accelerometer")) {
        QJsonObject accel = obj["accelerometer"].toObject();
        QVector3D newAccel(
            accel["x"].toVariant().toDouble(),
            accel["y"].toVariant().toDouble(),
            accel["z"].toVariant().toDouble()
        );
        
        // Validate accelerometer range: ±156 m/s² (±16g)
        const float MAX_ACCEL = 156.0f;
        if (qAbs(newAccel.x()) > MAX_ACCEL || qAbs(newAccel.y()) > MAX_ACCEL || qAbs(newAccel.z()) > MAX_ACCEL) {
            qWarning() << "Accelerometer out of range:" << newAccel << "(max ±" << MAX_ACCEL << "m/s²)";
            emit errorOccurred("Accelerometer value out of realistic range");
            return;
        }
        
        m_accelerometer = newAccel;
        emit accelerometerChanged();
        qDebug() << "Accelerometer:" << m_accelerometer;
    }
    
    // Parse magnetometer data
    if (obj.contains("magnetometer")) {
        QJsonObject mag = obj["magnetometer"].toObject();
        QVector3D newMag(
            mag["x"].toVariant().toDouble(),
            mag["y"].toVariant().toDouble(),
            mag["z"].toVariant().toDouble()
        );
        
        // Validate magnetometer range: ±1000 µT
        const float MAX_MAG = 1000.0f;
        if (qAbs(newMag.x()) > MAX_MAG || qAbs(newMag.y()) > MAX_MAG || qAbs(newMag.z()) > MAX_MAG) {
            qWarning() << "Magnetometer out of range:" << newMag << "(max ±" << MAX_MAG << "µT)";
            emit errorOccurred("Magnetometer value out of realistic range");
            return;
        }
        
        m_magnetometer = newMag;
        emit magnetometerChanged();
        qDebug() << "Magnetometer:" << m_magnetometer;
    }
    
    emit dataReceived("Sensor data updated");
}

void SensorDataReceiver::onExtrapolationTick()
{
    if (!m_ahrs) {
        return;
    }
    
    qint64 elapsedMs = m_lastPacketTimer.elapsed();
    m_extrapolationDuration = static_cast<quint32>(elapsedMs);
    emit extrapolationDurationChanged();
    
    if (elapsedMs > static_cast<qint64>(m_extrapolationMaxDuration)) {
        // Connection lost timeout
        m_extrapolationTimer->stop();
        m_isExtrapolating = false;
        emit isExtrapolatingChanged();
        emit connectionLost();
        qWarning() << "Connection lost: No data for" << elapsedMs << "ms (max:" << m_extrapolationMaxDuration << "ms)";
        return;
    }
    
    // Extrapolate with 16ms (1 timer tick) step
    float dt = 0.016f; // seconds
    m_ahrs->extrapolateOrientation(dt);
}

void SensorDataReceiver::processJitterBuffer()
{
    if (m_jitterBuffer.isEmpty()) {
        return;
    }
    
    qint64 currentTime = QDateTime::currentMSecsSinceEpoch();
    
    // Sort buffer by sequence_id (ascending order)
    std::sort(m_jitterBuffer.begin(), m_jitterBuffer.end(),
              [](const BufferedPacket &a, const BufferedPacket &b) {
                  return a.sequenceId < b.sequenceId;
              });
    
    // Process packets that have been buffered for at least jitterDelayMs
    QList<BufferedPacket>::iterator it = m_jitterBuffer.begin();
    while (it != m_jitterBuffer.end()) {
        qint64 bufferedDuration = currentTime - it->arrivalTime;
        
        if (bufferedDuration >= static_cast<qint64>(m_jitterDelayMs)) {
            // This packet has been held long enough - process it
            qDebug() << "Processing buffered packet seq:" << it->sequenceId 
                     << "after" << bufferedDuration << "ms";
            parseSensorData(it->data);
            
            // Remove from buffer
            it = m_jitterBuffer.erase(it);
            m_bufferedPackets = m_jitterBuffer.size();
            emit bufferedPacketsChanged();
        } else {
            // Packets are sorted by arrival time implicitly (FIFO)
            // If this packet isn't ready, neither are the remaining ones
            break;
        }
    }
}

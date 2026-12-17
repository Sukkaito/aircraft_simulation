#ifndef SENSORDATARECEIVER_H
#define SENSORDATARECEIVER_H

#include <QObject>
#include <QUdpSocket>
#include <QVector3D>
#include <QJsonDocument>
#include <QJsonObject>
#include <QTimer>
#include <QElapsedTimer>
#include <QQueue>
#include <QPair>

class SensorDataReceiver : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVector3D gyroscope READ gyroscope NOTIFY gyroscopeChanged)
    Q_PROPERTY(QVector3D accelerometer READ accelerometer NOTIFY accelerometerChanged)
    Q_PROPERTY(QVector3D magnetometer READ magnetometer NOTIFY magnetometerChanged)
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY isConnectedChanged)
    Q_PROPERTY(int port READ port WRITE setPort NOTIFY portChanged)
    Q_PROPERTY(QString ipAddress READ ipAddress WRITE setIpAddress NOTIFY ipAddressChanged)
    Q_PROPERTY(quint32 packetsReceived READ packetsReceived NOTIFY packetsReceivedChanged)
    Q_PROPERTY(quint32 packetsDropped READ packetsDropped NOTIFY packetsDroppedChanged)
    Q_PROPERTY(quint32 packetsOutOfOrder READ packetsOutOfOrder NOTIFY packetsOutOfOrderChanged)
    Q_PROPERTY(bool isExtrapolating READ isExtrapolating NOTIFY isExtrapolatingChanged)
    Q_PROPERTY(quint32 extrapolationDuration READ extrapolationDuration NOTIFY extrapolationDurationChanged)
    Q_PROPERTY(bool jitterBufferEnabled READ jitterBufferEnabled WRITE setJitterBufferEnabled NOTIFY jitterBufferEnabledChanged)
    Q_PROPERTY(quint32 jitterDelayMs READ jitterDelayMs WRITE setJitterDelayMs NOTIFY jitterDelayMsChanged)
    Q_PROPERTY(quint32 bufferedPackets READ bufferedPackets NOTIFY bufferedPacketsChanged)

public:
    explicit SensorDataReceiver(QObject *parent = nullptr);
    ~SensorDataReceiver();

    QVector3D gyroscope() const { return m_gyroscope; }
    QVector3D accelerometer() const { return m_accelerometer; }
    QVector3D magnetometer() const { return m_magnetometer; }
    bool isConnected() const { return m_isConnected; }
    int port() const { return m_port; }
    QString ipAddress() const { return m_ipAddress; }
    quint32 packetsReceived() const { return m_packetsReceived; }
    quint32 packetsDropped() const { return m_packetsDropped; }
    quint32 packetsOutOfOrder() const { return m_packetsOutOfOrder; }
    bool isExtrapolating() const { return m_isExtrapolating; }
    quint32 extrapolationDuration() const { return m_extrapolationDuration; }
    bool jitterBufferEnabled() const { return m_jitterBufferEnabled; }
    quint32 jitterDelayMs() const { return m_jitterDelayMs; }
    quint32 bufferedPackets() const { return m_bufferedPackets; }

    void setPort(int port);
    void setIpAddress(const QString &ipAddress);
    Q_INVOKABLE void setAhrs(class MadgwickAHRS *ahrs);
    void setJitterBufferEnabled(bool enabled);
    void setJitterDelayMs(quint32 delayMs);

    Q_INVOKABLE void startListening();
    Q_INVOKABLE void stopListening();

signals:
    void gyroscopeChanged();
    void accelerometerChanged();
    void magnetometerChanged();
    void isConnectedChanged();
    void portChanged();
    void ipAddressChanged();
    void dataReceived(const QString &message);
    void errorOccurred(const QString &error);
    void packetsReceivedChanged();
    void packetsDroppedChanged();
    void packetsOutOfOrderChanged();
    void connectionLost();
    void connectionRestored();
    void isExtrapolatingChanged();
    void extrapolationDurationChanged();
    void jitterBufferEnabledChanged();
    void jitterDelayMsChanged();
    void bufferedPacketsChanged();

private slots:
    void processPendingDatagrams();
    void onExtrapolationTick();
    void processJitterBuffer();

private:
    void parseSensorData(const QByteArray &data);
    quint32 calculateCRC32(const QByteArray &data);

    QUdpSocket *m_udpSocket;
    QVector3D m_gyroscope;
    QVector3D m_accelerometer;
    QVector3D m_magnetometer;
    bool m_isConnected;
    quint16 m_port;
    QString m_ipAddress;
    
    // UDP reliability tracking
    quint32 m_lastSequenceId;
    quint32 m_packetsReceived;
    quint32 m_packetsDropped;
    quint32 m_packetsOutOfOrder;
    
    // Extrapolation during packet loss
    class MadgwickAHRS *m_ahrs;
    QTimer *m_extrapolationTimer;
    QElapsedTimer m_lastPacketTimer;
    quint32 m_extrapolationMaxDuration; // milliseconds (default: 500)
    bool m_isExtrapolating;
    quint32 m_extrapolationDuration;
    
    // Jitter buffer
    struct BufferedPacket {
        QByteArray data;
        qint64 arrivalTime; // milliseconds since epoch
        quint32 sequenceId;
    };
    QList<BufferedPacket> m_jitterBuffer;
    QTimer *m_jitterProcessTimer;
    bool m_jitterBufferEnabled; // can be toggled on/off
    quint32 m_jitterDelayMs; // milliseconds (default: 100)
    quint32 m_bufferedPackets;
};

#endif // SENSORDATARECEIVER_H

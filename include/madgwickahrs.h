#ifndef MADGWICKAHRS_H
#define MADGWICKAHRS_H

#include <QObject>
#include <QVector3D>
#include <QQuaternion>
#include <cmath>

class MadgwickAHRS : public QObject
{
    Q_OBJECT
    Q_PROPERTY(float beta READ beta WRITE setBeta NOTIFY betaChanged)
    Q_PROPERTY(float samplePeriod READ samplePeriod WRITE setSamplePeriod NOTIFY samplePeriodChanged)
    Q_PROPERTY(QVector3D eulerAngles READ eulerAngles NOTIFY eulerAnglesChanged)
    Q_PROPERTY(float roll READ roll NOTIFY eulerAnglesChanged)
    Q_PROPERTY(float pitch READ pitch NOTIFY eulerAnglesChanged)
    Q_PROPERTY(float yaw READ yaw NOTIFY eulerAnglesChanged)
    Q_PROPERTY(bool useMagnetometer READ useMagnetometer WRITE setUseMagnetometer NOTIFY useMagnetometerChanged)
    Q_PROPERTY(bool enableDynamicBeta READ enableDynamicBeta WRITE setEnableDynamicBeta NOTIFY enableDynamicBetaChanged)
    Q_PROPERTY(float stationaryThreshold READ stationaryThreshold WRITE setStationaryThreshold NOTIFY stationaryThresholdChanged)
    Q_PROPERTY(float minBeta READ minBeta WRITE setMinBeta NOTIFY minBetaChanged)
    Q_PROPERTY(float maxBeta READ maxBeta WRITE setMaxBeta NOTIFY maxBetaChanged)

public:
    explicit MadgwickAHRS(QObject *parent = nullptr);

    // Getters
    float beta() const { return m_beta; }
    float samplePeriod() const { return m_samplePeriod; }
    QVector3D eulerAngles() const { return m_eulerAngles; }
    float roll() const { return m_eulerAngles.x(); }
    float pitch() const { return m_eulerAngles.y(); }
    float yaw() const { return m_eulerAngles.z(); }
    bool useMagnetometer() const { return m_useMagnetometer; }
    bool enableDynamicBeta() const { return m_enableDynamicBeta; }
    float stationaryThreshold() const { return m_stationaryThreshold; }
    float minBeta() const { return m_minBeta; }
    float maxBeta() const { return m_maxBeta; }

    // Setters
    void setBeta(float beta);
    void setSamplePeriod(float period);
    void setUseMagnetometer(bool use);
    void setEnableDynamicBeta(bool enable);
    void setStationaryThreshold(float threshold);
    void setMinBeta(float beta);
    void setMaxBeta(float beta);

    // Update methods
    Q_INVOKABLE void update(const QVector3D &gyroscope, 
                           const QVector3D &accelerometer, 
                           const QVector3D &magnetometer);
    
    Q_INVOKABLE void updateIMU(const QVector3D &gyroscope, 
                              const QVector3D &accelerometer);
    
    Q_INVOKABLE void reset();
    
    // Extrapolation for packet loss recovery
    void extrapolateOrientation(float dt);

signals:
    void betaChanged();
    void samplePeriodChanged();
    void eulerAnglesChanged();
    void useMagnetometerChanged();
    void enableDynamicBetaChanged();
    void stationaryThresholdChanged();
    void minBetaChanged();
    void maxBetaChanged();

private:
    void quaternionToEuler();
    float invSqrt(float x);
    void updateWithMagnetometer(const QVector3D &gyroscope, 
                               const QVector3D &accelerometer, 
                               const QVector3D &magnetometer);
    void updateDynamicBeta(const QVector3D &accelerometer);

    // Quaternion of sensor frame relative to auxiliary frame
    QQuaternion m_quaternion;
    
    // Algorithm gain
    float m_beta;
    
    // Sample period (seconds)
    float m_samplePeriod;
    
    // Euler angles in degrees (roll, pitch, yaw)
    QVector3D m_eulerAngles;
    
    // Use magnetometer for 9-DOF fusion (true) or IMU-only 6-DOF (false)
    bool m_useMagnetometer;

    // Dynamic Beta
    bool m_enableDynamicBeta;
    float m_stationaryThreshold; // Threshold in m/s^2 to consider stationary
    float m_baseBeta; // Store the user-set beta to restore it
    float m_minBeta;
    float m_maxBeta;
    
    // Last known gyroscope data for extrapolation during packet loss
    QVector3D m_lastGyroscope;
};

#endif // MADGWICKAHRS_H

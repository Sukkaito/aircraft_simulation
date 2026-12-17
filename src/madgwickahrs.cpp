#include "madgwickahrs.h"
#include <QDebug>

MadgwickAHRS::MadgwickAHRS(QObject *parent)
    : QObject(parent)
    , m_quaternion(1.0f, 0.0f, 0.0f, 0.0f)  // Identity quaternion
    , m_beta(0.033f)  // Algorithm gain (lower = slower convergence, more stable)
    , m_samplePeriod(0.1f)  // 10 Hz default
    , m_eulerAngles(0.0f, 0.0f, 0.0f)
    , m_useMagnetometer(false)  // Default to IMU-only mode (no drift)
    , m_enableDynamicBeta(false)
    , m_stationaryThreshold(0.5f) // 0.5 m/s^2 tolerance around 9.81 m/s^2
    , m_baseBeta(0.033f)
    , m_minBeta(0.033f)
    , m_maxBeta(0.5f)
    , m_lastGyroscope(0.0f, 0.0f, 0.0f)
{
}

void MadgwickAHRS::setBeta(float beta)
{
    if (m_beta != beta) {
        m_beta = beta;
        m_baseBeta = beta; // Update base beta when user sets it manually
        emit betaChanged();
    }
}

void MadgwickAHRS::setSamplePeriod(float period)
{
    if (m_samplePeriod != period) {
        m_samplePeriod = period;
        emit samplePeriodChanged();
    }
}

void MadgwickAHRS::setUseMagnetometer(bool use)
{
    if (m_useMagnetometer != use) {
        m_useMagnetometer = use;
        emit useMagnetometerChanged();
        qDebug() << "Magnetometer" << (use ? "enabled" : "disabled") 
                 << "- Mode:" << (use ? "9-DOF (with drift to magnetic north)" : "6-DOF IMU-only (no drift)");
    }
}

void MadgwickAHRS::setEnableDynamicBeta(bool enable)
{
    if (m_enableDynamicBeta != enable) {
        m_enableDynamicBeta = enable;
        if (!enable) {
            // Restore base beta when disabling
            m_beta = m_baseBeta;
            emit betaChanged();
        }
        emit enableDynamicBetaChanged();
    }
}

void MadgwickAHRS::setStationaryThreshold(float threshold)
{
    if (m_stationaryThreshold != threshold) {
        m_stationaryThreshold = threshold;
        emit stationaryThresholdChanged();
    }
}

void MadgwickAHRS::setMinBeta(float beta)
{
    if (m_minBeta != beta) {
        m_minBeta = beta;
        emit minBetaChanged();
    }
}

void MadgwickAHRS::setMaxBeta(float beta)
{
    if (m_maxBeta != beta) {
        m_maxBeta = beta;
        emit maxBetaChanged();
    }
}

void MadgwickAHRS::reset()
{
    m_quaternion = QQuaternion(1.0f, 0.0f, 0.0f, 0.0f);
    m_eulerAngles = QVector3D(0.0f, 0.0f, 0.0f);
    emit eulerAnglesChanged();
}

float MadgwickAHRS::invSqrt(float x)
{
    // Fast inverse square root
    return 1.0f / std::sqrt(x);
}

void MadgwickAHRS::update(const QVector3D &gyroscope, 
                         const QVector3D &accelerometer, 
                         const QVector3D &magnetometer)
{
    // Choose mode based on useMagnetometer flag
    if (m_enableDynamicBeta) {
        updateDynamicBeta(accelerometer);
    }

    if (m_useMagnetometer) {
        // 9-DOF mode: Use magnetometer for absolute heading (may drift to magnetic north)
        updateWithMagnetometer(gyroscope, accelerometer, magnetometer);
    } else {
        // 6-DOF IMU-only mode: Ignore magnetometer (no magnetic drift, but yaw may drift slowly)
        updateIMU(gyroscope, accelerometer);
    }
}

void MadgwickAHRS::updateWithMagnetometer(const QVector3D &gyroscope, 
                                          const QVector3D &accelerometer, 
                                          const QVector3D &magnetometer)
{
    // Store gyroscope for dead-reckoning extrapolation
    m_lastGyroscope = gyroscope;
    
    float q0 = m_quaternion.scalar();
    float q1 = m_quaternion.x();
    float q2 = m_quaternion.y();
    float q3 = m_quaternion.z();

    // Android gyroscope is already in radians/sec, no conversion needed
    float gx = gyroscope.x();
    float gy = gyroscope.y();
    float gz = gyroscope.z();
    
    // Android accelerometer includes gravity (m/s²)
    float ax = accelerometer.x();
    float ay = accelerometer.y();
    float az = accelerometer.z();
    
    // Android magnetometer in microtesla (µT)
    float mx = magnetometer.x();
    float my = magnetometer.y();
    float mz = magnetometer.z();

    // Auxiliary variables to avoid repeated arithmetic
    float q0q0 = q0 * q0;
    float q0q1 = q0 * q1;
    float q0q2 = q0 * q2;
    float q0q3 = q0 * q3;
    float q1q1 = q1 * q1;
    float q1q2 = q1 * q2;
    float q1q3 = q1 * q3;
    float q2q2 = q2 * q2;
    float q2q3 = q2 * q3;
    float q3q3 = q3 * q3;

    // Normalize accelerometer measurement
    float recipNorm = invSqrt(ax * ax + ay * ay + az * az);
    ax *= recipNorm;
    ay *= recipNorm;
    az *= recipNorm;

    // Normalize magnetometer measurement
    recipNorm = invSqrt(mx * mx + my * my + mz * mz);
    mx *= recipNorm;
    my *= recipNorm;
    mz *= recipNorm;

    // Reference direction of Earth's magnetic field
    float hx = 2.0f * (mx * (0.5f - q2q2 - q3q3) + my * (q1q2 - q0q3) + mz * (q1q3 + q0q2));
    float hy = 2.0f * (mx * (q1q2 + q0q3) + my * (0.5f - q1q1 - q3q3) + mz * (q2q3 - q0q1));
    float bx = std::sqrt(hx * hx + hy * hy);
    float bz = 2.0f * (mx * (q1q3 - q0q2) + my * (q2q3 + q0q1) + mz * (0.5f - q1q1 - q2q2));

    // Gradient descent algorithm corrective step
    float s0, s1, s2, s3;
    
    // Compute feedback only if accelerometer measurement valid
    if (!((ax == 0.0f) && (ay == 0.0f) && (az == 0.0f))) {
        // Gradient descent algorithm corrective step
        s0 = -2.0f * (q2 * (2.0f * q1q3 - 2.0f * q0q2 - ax) + q3 * (2.0f * q0q1 + 2.0f * q2q3 - ay) - 2.0f * bz * q2 * (bx * (0.5f - q2q2 - q3q3) + bz * (q1q3 - q0q2) - mx) + (-bx * q3 + bz * q1) * (bx * (q1q2 - q0q3) + bz * (q0q1 + q2q3) - my) + bx * q2 * (bx * (q0q2 + q1q3) + bz * (0.5f - q1q1 - q2q2) - mz));
        s1 = 2.0f * (q1 * (2.0f * q1q3 - 2.0f * q0q2 - ax) + q0 * (2.0f * q0q1 + 2.0f * q2q3 - ay) - 4.0f * q1 * (1.0f - 2.0f * q1q1 - 2.0f * q2q2 - az) + bz * q3 * (bx * (0.5f - q2q2 - q3q3) + bz * (q1q3 - q0q2) - mx) + (bx * q2 + bz * q0) * (bx * (q1q2 - q0q3) + bz * (q0q1 + q2q3) - my) + (bx * q3 - 2.0f * bz * q1) * (bx * (q0q2 + q1q3) + bz * (0.5f - q1q1 - q2q2) - mz));
        s2 = 2.0f * (q0 * (2.0f * q1q3 - 2.0f * q0q2 - ax) + q3 * (2.0f * q0q1 + 2.0f * q2q3 - ay) - 4.0f * q2 * (1.0f - 2.0f * q1q1 - 2.0f * q2q2 - az) + (-2.0f * bx * q2 - bz * q0) * (bx * (0.5f - q2q2 - q3q3) + bz * (q1q3 - q0q2) - mx) + (bx * q1 + bz * q3) * (bx * (q1q2 - q0q3) + bz * (q0q1 + q2q3) - my) + (bx * q0 - 2.0f * bz * q2) * (bx * (q0q2 + q1q3) + bz * (0.5f - q1q1 - q2q2) - mz));
        s3 = 2.0f * (q1 * (2.0f * q0q1 + 2.0f * q2q3 - ay) - q2 * (2.0f * q1q3 - 2.0f * q0q2 - ax) - 4.0f * q3 * (1.0f - 2.0f * q1q1 - 2.0f * q2q2 - az) + (-2.0f * bx * q3 + bz * q1) * (bx * (0.5f - q2q2 - q3q3) + bz * (q1q3 - q0q2) - mx) + (-bx * q0 + bz * q2) * (bx * (q1q2 - q0q3) + bz * (q0q1 + q2q3) - my) + bx * q1 * (bx * (q0q2 + q1q3) + bz * (0.5f - q1q1 - q2q2) - mz));
        
        recipNorm = invSqrt(s0 * s0 + s1 * s1 + s2 * s2 + s3 * s3);
        s0 *= recipNorm;
        s1 *= recipNorm;
        s2 *= recipNorm;
        s3 *= recipNorm;

        // Apply feedback step
        float qDot0 = 0.5f * (-q1 * gx - q2 * gy - q3 * gz) - m_beta * s0;
        float qDot1 = 0.5f * (q0 * gx + q2 * gz - q3 * gy) - m_beta * s1;
        float qDot2 = 0.5f * (q0 * gy - q1 * gz + q3 * gx) - m_beta * s2;
        float qDot3 = 0.5f * (q0 * gz + q1 * gy - q2 * gx) - m_beta * s3;

        // Integrate rate of change of quaternion to yield quaternion
        q0 += qDot0 * m_samplePeriod;
        q1 += qDot1 * m_samplePeriod;
        q2 += qDot2 * m_samplePeriod;
        q3 += qDot3 * m_samplePeriod;

        // Normalize quaternion
        recipNorm = invSqrt(q0 * q0 + q1 * q1 + q2 * q2 + q3 * q3);
        q0 *= recipNorm;
        q1 *= recipNorm;
        q2 *= recipNorm;
        q3 *= recipNorm;

        m_quaternion = QQuaternion(q0, q1, q2, q3);
        quaternionToEuler();
        emit eulerAnglesChanged();
    }
}

void MadgwickAHRS::updateIMU(const QVector3D &gyroscope, 
                            const QVector3D &accelerometer)
{
    // Store gyroscope for dead-reckoning extrapolation
    m_lastGyroscope = gyroscope;
    
    if (m_enableDynamicBeta) {
        updateDynamicBeta(accelerometer);
    }

    float q0 = m_quaternion.scalar();
    float q1 = m_quaternion.x();
    float q2 = m_quaternion.y();
    float q3 = m_quaternion.z();

    // Android gyroscope is already in radians/sec, no conversion needed
    float gx = gyroscope.x();
    float gy = gyroscope.y();
    float gz = gyroscope.z();

    // Android accelerometer includes gravity (m/s²)
    float ax = accelerometer.x();
    float ay = accelerometer.y();
    float az = accelerometer.z();

    // Rate of change of quaternion from gyroscope
    float qDot0 = 0.5f * (-q1 * gx - q2 * gy - q3 * gz);
    float qDot1 = 0.5f * (q0 * gx + q2 * gz - q3 * gy);
    float qDot2 = 0.5f * (q0 * gy - q1 * gz + q3 * gx);
    float qDot3 = 0.5f * (q0 * gz + q1 * gy - q2 * gx);

    // Compute feedback only if accelerometer measurement valid
    if (!((ax == 0.0f) && (ay == 0.0f) && (az == 0.0f))) {
        // Normalize accelerometer measurement
        float recipNorm = invSqrt(ax * ax + ay * ay + az * az);
        ax *= recipNorm;
        ay *= recipNorm;
        az *= recipNorm;

        // Auxiliary variables to avoid repeated arithmetic
        float _2q0 = 2.0f * q0;
        float _2q1 = 2.0f * q1;
        float _2q2 = 2.0f * q2;
        float _2q3 = 2.0f * q3;
        float _4q0 = 4.0f * q0;
        float _4q1 = 4.0f * q1;
        float _4q2 = 4.0f * q2;
        float _8q1 = 8.0f * q1;
        float _8q2 = 8.0f * q2;
        float q0q0 = q0 * q0;
        float q1q1 = q1 * q1;
        float q2q2 = q2 * q2;
        float q3q3 = q3 * q3;

        // Gradient descent algorithm corrective step
        float s0 = _4q0 * q2q2 + _2q2 * ax + _4q0 * q1q1 - _2q1 * ay;
        float s1 = _4q1 * q3q3 - _2q3 * ax + 4.0f * q0q0 * q1 - _2q0 * ay - _4q1 + _8q1 * q1q1 + _8q1 * q2q2 + _4q1 * az;
        float s2 = 4.0f * q0q0 * q2 + _2q0 * ax + _4q2 * q3q3 - _2q3 * ay - _4q2 + _8q2 * q1q1 + _8q2 * q2q2 + _4q2 * az;
        float s3 = 4.0f * q1q1 * q3 - _2q1 * ax + 4.0f * q2q2 * q3 - _2q2 * ay;
        
        recipNorm = invSqrt(s0 * s0 + s1 * s1 + s2 * s2 + s3 * s3);
        s0 *= recipNorm;
        s1 *= recipNorm;
        s2 *= recipNorm;
        s3 *= recipNorm;

        // Apply feedback step
        qDot0 -= m_beta * s0;
        qDot1 -= m_beta * s1;
        qDot2 -= m_beta * s2;
        qDot3 -= m_beta * s3;
    }

    // Integrate rate of change of quaternion to yield quaternion
    q0 += qDot0 * m_samplePeriod;
    q1 += qDot1 * m_samplePeriod;
    q2 += qDot2 * m_samplePeriod;
    q3 += qDot3 * m_samplePeriod;

    // Normalize quaternion
    float recipNorm = invSqrt(q0 * q0 + q1 * q1 + q2 * q2 + q3 * q3);
    q0 *= recipNorm;
    q1 *= recipNorm;
    q2 *= recipNorm;
    q3 *= recipNorm;

    m_quaternion = QQuaternion(q0, q1, q2, q3);
    quaternionToEuler();
    emit eulerAnglesChanged();
}

void MadgwickAHRS::quaternionToEuler()
{
    float q0 = m_quaternion.scalar();
    float q1 = m_quaternion.x();
    float q2 = m_quaternion.y();
    float q3 = m_quaternion.z();

    // Roll (x-axis rotation)
    float sinr_cosp = 2.0f * (q0 * q1 + q2 * q3);
    float cosr_cosp = 1.0f - 2.0f * (q1 * q1 + q2 * q2);
    float roll = std::atan2(sinr_cosp, cosr_cosp);

    // Pitch (y-axis rotation)
    float sinp = 2.0f * (q0 * q2 - q3 * q1);
    float pitch;
    if (std::abs(sinp) >= 1.0f)
        pitch = std::copysign(M_PI / 2.0f, sinp); // Use 90 degrees if out of range
    else
        pitch = std::asin(sinp);

    // Yaw (z-axis rotation)
    float siny_cosp = 2.0f * (q0 * q3 + q1 * q2);
    float cosy_cosp = 1.0f - 2.0f * (q2 * q2 + q3 * q3);
    float yaw = std::atan2(siny_cosp, cosy_cosp);

    // Convert to degrees
    m_eulerAngles = QVector3D(
        roll * 180.0f / M_PI,
        pitch * 180.0f / M_PI,
        yaw * 180.0f / M_PI
    );
}

void MadgwickAHRS::updateDynamicBeta(const QVector3D &accelerometer)
{
    // Calculate accelerometer magnitude
    float ax = accelerometer.x();
    float ay = accelerometer.y();
    float az = accelerometer.z();
    float magnitude = std::sqrt(ax * ax + ay * ay + az * az);

    // Standard gravity is approx 9.81 m/s^2
    const float gravity = 9.81f;
    
    // Calculate error from gravity
    float error = std::abs(magnitude - gravity);

    // Smooth transition logic
    // If error is 0 (stationary), use maxBeta (fast convergence)
    // If error >= threshold (moving), use minBeta (trust gyro)
    
    float targetBeta;
    
    if (error >= m_stationaryThreshold) {
        targetBeta = m_minBeta;
    } else {
        // Linear interpolation based on error
        // factor 1.0 when error is 0, factor 0.0 when error is threshold
        float factor = 1.0f - (error / m_stationaryThreshold);
        targetBeta = m_minBeta + factor * (m_maxBeta - m_minBeta);
    }

    if (m_beta != targetBeta) {
        m_beta = targetBeta;
        emit betaChanged();
    }
}

void MadgwickAHRS::extrapolateOrientation(float dt)
{
    // Dead reckoning: Integrate angular velocity to update quaternion
    // Using the formula: dq = 0.5 * q * omega
    // where omega is a pure quaternion (0, gx, gy, gz)
    
    float q0 = m_quaternion.scalar();
    float q1 = m_quaternion.x();
    float q2 = m_quaternion.y();
    float q3 = m_quaternion.z();

    float gx = m_lastGyroscope.x();
    float gy = m_lastGyroscope.y();
    float gz = m_lastGyroscope.z();

    // Rate of change of quaternion from gyroscope (no acceleration correction)
    // dq = 0.5 * q * omega
    float qDot0 = 0.5f * (-q1 * gx - q2 * gy - q3 * gz);
    float qDot1 = 0.5f * (q0 * gx + q2 * gz - q3 * gy);
    float qDot2 = 0.5f * (q0 * gy - q1 * gz + q3 * gx);
    float qDot3 = 0.5f * (q0 * gz + q1 * gy - q2 * gx);

    // Integrate rate of change of quaternion to yield quaternion
    q0 += qDot0 * dt;
    q1 += qDot1 * dt;
    q2 += qDot2 * dt;
    q3 += qDot3 * dt;

    // Normalize quaternion to prevent numerical drift
    float recipNorm = invSqrt(q0 * q0 + q1 * q1 + q2 * q2 + q3 * q3);
    q0 *= recipNorm;
    q1 *= recipNorm;
    q2 *= recipNorm;
    q3 *= recipNorm;

    m_quaternion = QQuaternion(q0, q1, q2, q3);
    quaternionToEuler();
    emit eulerAnglesChanged();
}

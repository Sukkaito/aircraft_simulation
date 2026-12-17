#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QDebug>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include "sensordatareceiver.h"
#include "madgwickahrs.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    // Register SensorDataReceiver as QML type
    qmlRegisterType<SensorDataReceiver>("SensorModule", 1, 0, "SensorDataReceiver");
    
    // Register MadgwickAHRS as QML type
    qmlRegisterType<MadgwickAHRS>("SensorModule", 1, 0, "MadgwickAHRS");

    QQmlApplicationEngine engine;
    
    // Debug: Check if resource exists
    qDebug() << "Checking ALL resources:";
    QDirIterator it(":/", QDirIterator::Subdirectories);
    while (it.hasNext()) {
        QString path = it.next();
        if (path.contains("Airbus") || path.contains("mesh") || path.contains("Texture")) {
            qDebug() << path;
        }
    }
    
    // Check OBJ file validity
    QFile qmlFile(":/models/Airbus_A310/Airbus_A310.qml");
    if (qmlFile.open(QIODevice::ReadOnly)) {
        qDebug() << "QML file size:" << qmlFile.size();
        qDebug() << "QML content preview:" << qmlFile.read(300);
        qmlFile.close();
    }
    
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("untitled", "Main");

    return app.exec();
}

cmake_minimum_required(VERSION 3.16)

project(untitled VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Quick Quick3D Network)

qt_standard_project_setup(REQUIRES 6.8)

# Include directories
include_directories(${CMAKE_SOURCE_DIR}/include)

qt_add_executable(appuntitled
    src/main.cpp
    src/sensordatareceiver.cpp
    src/madgwickahrs.cpp
    include/sensordatareceiver.h
    include/madgwickahrs.h
)

qt_add_qml_module(appuntitled
    URI untitled
    QML_FILES
        qml/Main.qml
        qml/AttitudeIndicator.qml
        qml/AttitudeIndicatorCombined.qml
        qml/SensorDisplay.qml
        models/Airbus_A310/Airbus_A310.qml
    RESOURCES
        models/Airbus_A310/meshes/plane_Cylinder_004_Cylinder_009_mesh8.mesh
        models/Airbus_A310/maps/texture.png
)

# Qt for iOS sets MACOSX_BUNDLE_GUI_IDENTIFIER automatically since Qt 6.1.
# If you are developing for iOS or macOS you should consider setting an
# explicit, fixed bundle identifier manually though.
set_target_properties(appuntitled PROPERTIES
#    MACOSX_BUNDLE_GUI_IDENTIFIER com.example.appuntitled
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(appuntitled
    PRIVATE Qt6::Quick Qt6::Quick3D Qt6::Network
)

include(GNUInstallDirs)
install(TARGETS appuntitled
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

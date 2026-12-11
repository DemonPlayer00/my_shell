cmake_minimum_required(VERSION 3.21)

project(caelestia-ime LANGUAGES CXX)

find_package(Qt6 6.9 REQUIRED COMPONENTS Core Qml DBus)

qt_standard_project_setup(REQUIRES 6.9)

qt_add_qml_module(caelestia-ime
    URI Caelestia.Ime
    VERSION 1.0
    SOURCES
        src/kimpanel.cpp
        src/kimpanel.hpp
)

target_include_directories(caelestia-ime PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")
target_link_libraries(caelestia-ime PRIVATE Qt6::DBus)

install(TARGETS caelestia-ime caelestia-imeplugin
    LIBRARY DESTINATION Caelestia/Ime
    RUNTIME DESTINATION Caelestia/Ime
)

install(FILES
    "${CMAKE_CURRENT_BINARY_DIR}/qmldir"
    "${CMAKE_CURRENT_BINARY_DIR}/caelestia-ime.qmltypes"
    DESTINATION Caelestia/Ime
)

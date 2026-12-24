cmake_minimum_required(VERSION 3.21)
project(Tahoma2DMobile VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Quick QuickControls2 OpenGL)
qt_policy(SET QTP0001 NEW)

qt_add_executable(tahoma2d_mobile
  main.cpp
  MobileStudioBridge.h
  MobileStudioBridge.cpp
  SheetItem.h
  SheetItem.cpp
)

set_target_properties(tahoma2d_mobile PROPERTIES
  QT_ANDROID_PACKAGE_NAME "io.github.nickstupendous.tahoma2dmobile"
  QT_ANDROID_VERSION_NAME "0.1.0"
  QT_ANDROID_VERSION_CODE 1
  QT_ANDROID_MIN_SDK_VERSION 26
  QT_ANDROID_TARGET_SDK_VERSION 34
)

qt_add_qml_module(tahoma2d_mobile
  URI TahomaMobile
  VERSION 1.0
  QML_FILES
    Main.qml
)

target_link_libraries(tahoma2d_mobile PRIVATE
  Qt6::Core
  Qt6::Gui
  Qt6::Quick
  Qt6::QuickControls2
  Qt6::OpenGL
)

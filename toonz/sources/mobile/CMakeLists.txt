cmake_minimum_required(VERSION 3.21)
project(Tahoma2DMobile VERSION 0.2.0 LANGUAGES C CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

option(TAHOMA_HAS_ENGINE "Link Tahoma2D tnzcore/toonzlib engine targets" OFF)
set(TAHOMA_ENGINE_BUILD_DIR "" CACHE PATH "Path to built Tahoma2D engine directory")

find_package(Qt6 REQUIRED COMPONENTS Core Gui Quick QuickControls2 OpenGL)
if(COMMAND qt_policy)
  qt_policy(SET QTP0002 NEW)
endif()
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
  QT_ANDROID_VERSION_NAME "0.2.0"
  QT_ANDROID_VERSION_CODE 2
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

if(TAHOMA_HAS_ENGINE)
  set(TOONZ_INC "${CMAKE_CURRENT_SOURCE_DIR}/../include")
  target_compile_definitions(tahoma2d_mobile PRIVATE TAHOMA_HAS_ENGINE=1 LINUX TARGET_OS_LINUX TNZ_LITTLE_ENDIAN=1)
  target_include_directories(tahoma2d_mobile PRIVATE
    "${TAHOMA_ENGINE_BUILD_DIR}/android_compat"
    "${TOONZ_INC}"
    "${TOONZ_INC}/toonz"
    "${TOONZ_INC}/toonzlib"
  )
  target_link_directories(tahoma2d_mobile PRIVATE
    "${TAHOMA_ENGINE_BUILD_DIR}/lib/tahoma2d"
  )
  target_link_libraries(tahoma2d_mobile PRIVATE
    toonzlib
    image
    tnzext
    tnzbase
    tnzcore
  )
  set_property(TARGET tahoma2d_mobile APPEND PROPERTY QT_ANDROID_EXTRA_LIBS
    "/home/nick/Qt/6.8.3/android_arm64_v8a/lib/libQt6Widgets_arm64-v8a.so"
    "/usr/lib/android-sdk/ndk/26.1.10909125/toolchains/llvm/prebuilt/linux-x86_64/lib/clang/17/lib/linux/aarch64/libomp.so"
    "${TAHOMA_ENGINE_BUILD_DIR}/lib/tahoma2d/libtnzcore.so"
    "${TAHOMA_ENGINE_BUILD_DIR}/lib/tahoma2d/libtnzbase.so"
    "${TAHOMA_ENGINE_BUILD_DIR}/lib/tahoma2d/libtnzext.so"
    "${TAHOMA_ENGINE_BUILD_DIR}/lib/tahoma2d/libimage.so"
    "${TAHOMA_ENGINE_BUILD_DIR}/lib/tahoma2d/libtoonzlib.so"
  )
endif()

if(ANDROID)
  set_property(TARGET tahoma2d_mobile PROPERTY QT_ANDROID_PACKAGE_SOURCE_DIR
               "${CMAKE_CURRENT_SOURCE_DIR}/android")
endif()

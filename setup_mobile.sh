#!/usr/bin/env bash
set -euo pipefail
mkdir -p toonz/sources/mobile

cat << 'EOF' > toonz/sources/mobile/CMakeLists.txt
cmake_minimum_required(VERSION 3.21)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Quick QuickControls2 OpenGL)

qt_add_executable(tahoma2d_mobile
  main.cpp
  MobileStudioBridge.h
  MobileStudioBridge.cpp
  SheetItem.h
  SheetItem.cpp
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
EOF

cat << 'EOF' > toonz/sources/mobile/MobileStudioBridge.h
#pragma once

#include <QColor>
#include <QImage>
#include <QObject>
#include <QPointF>
#include <QSize>
#include <QString>
#include <QTimer>
#include <QVector>

class MobileStudioBridge : public QObject {
  Q_OBJECT
  Q_PROPERTY(QString activeTool READ activeTool WRITE setActiveTool NOTIFY activeToolChanged)
  Q_PROPERTY(QColor brushColor READ brushColor WRITE setBrushColor NOTIFY brushColorChanged)
  Q_PROPERTY(qreal brushSize READ brushSize WRITE setBrushSize NOTIFY brushSizeChanged)
  Q_PROPERTY(int currentFrame READ currentFrame WRITE setCurrentFrame NOTIFY currentFrameChanged)
  Q_PROPERTY(int frameCount READ frameCount NOTIFY frameCountChanged)
  Q_PROPERTY(int fps READ fps WRITE setFps NOTIFY fpsChanged)
  Q_PROPERTY(bool playing READ playing NOTIFY playingChanged)
  Q_PROPERTY(bool onionSkin READ onionSkin WRITE setOnionSkin NOTIFY onionSkinChanged)
  Q_PROPERTY(bool penOnly READ penOnly WRITE setPenOnly NOTIFY penOnlyChanged)

public:
  explicit MobileStudioBridge(QObject *parent = nullptr);

  QString activeTool() const { return m_activeTool; }
  void setActiveTool(const QString &tool);

  QColor brushColor() const { return m_brushColor; }
  void setBrushColor(const QColor &color);

  qreal brushSize() const { return m_brushSize; }
  void setBrushSize(qreal size);

  int currentFrame() const { return m_currentFrame; }
  void setCurrentFrame(int frame);

  int frameCount() const { return m_frames.size(); }

  int fps() const { return m_fps; }
  void setFps(int fps);

  bool playing() const { return m_playing; }
  bool onionSkin() const { return m_onionSkin; }
  void setOnionSkin(bool enabled);

  bool penOnly() const { return m_penOnly; }
  void setPenOnly(bool enabled);

  void ensureSurfaceSize(const QSize &size);
  const QImage &currentImage() const;
  const QImage *prevImage() const;

  Q_INVOKABLE void beginStroke(qreal x, qreal y);
  Q_INVOKABLE void appendPoint(qreal x, qreal y);
  Q_INVOKABLE void endStroke();
  Q_INVOKABLE void undo();
  Q_INVOKABLE void redo();
  Q_INVOKABLE void addFrame();
  Q_INVOKABLE void togglePlay();

signals:
  void activeToolChanged();
  void brushColorChanged();
  void brushSizeChanged();
  void currentFrameChanged();
  void frameCountChanged();
  void fpsChanged();
  void playingChanged();
  void onionSkinChanged();
  void penOnlyChanged();
  void canvasDirty(const QRect &dirtyRect);
  void canvasReset();

private:
  QImage makeBlankFrame() const;
  void pushUndoSnapshot();

  QSize m_surfaceSize = QSize(720, 1600);
  QString m_activeTool = QStringLiteral("brush");
  QColor m_brushColor = QColor(QStringLiteral("#23212C"));
  qreal m_brushSize = 7.0;
  int m_currentFrame = 0;
  int m_fps = 12;
  bool m_playing = false;
  bool m_onionSkin = true;
  bool m_penOnly = false;
  bool m_stroking = false;
  QPointF m_lastPt;
  QVector<QImage> m_frames;
  QVector<QImage> m_undoStack;
  QVector<QImage> m_redoStack;
  QTimer m_playTimer;
};
EOF

cat << 'EOF' > toonz/sources/mobile/MobileStudioBridge.cpp
#include "MobileStudioBridge.h"

#include <QPainter>
#include <QtGlobal>
#include <QtMath>

MobileStudioBridge::MobileStudioBridge(QObject *parent) : QObject(parent) {
  m_frames.reserve(4);
  for (int i = 0; i < 4; ++i)
    m_frames.append(makeBlankFrame());

  m_playTimer.setInterval(1000 / m_fps);
  connect(&m_playTimer, &QTimer::timeout, this, [this]() {
    if (m_frames.isEmpty())
      return;
    m_currentFrame = (m_currentFrame + 1) % m_frames.size();
    emit currentFrameChanged();
    emit canvasReset();
  });
}

QImage MobileStudioBridge::makeBlankFrame() const {
  QImage img(m_surfaceSize, QImage::Format_ARGB32_Premultiplied);
  img.fill(Qt::transparent);
  return img;
}

void MobileStudioBridge::ensureSurfaceSize(const QSize &size) {
  if (size.width() <= 0 || size.height() <= 0)
    return;
  const QSize capped(qMin(size.width(), 1080), qMin(size.height(), 2400));
  if (capped == m_surfaceSize)
    return;
  m_surfaceSize = capped;
  for (QImage &frame : m_frames) {
    QImage resized = makeBlankFrame();
    QPainter p(&resized);
    p.drawImage(0, 0, frame);
    frame = std::move(resized);
  }
  m_undoStack.clear();
  m_redoStack.clear();
  emit canvasReset();
}

const QImage &MobileStudioBridge::currentImage() const {
  return m_frames[m_currentFrame];
}

const QImage *MobileStudioBridge::prevImage() const {
  if (!m_onionSkin || m_currentFrame <= 0 || m_currentFrame >= m_frames.size())
    return nullptr;
  return &m_frames[m_currentFrame - 1];
}

void MobileStudioBridge::pushUndoSnapshot() {
  constexpr int kMaxUndo = 12;
  if (m_undoStack.size() >= kMaxUndo)
    m_undoStack.removeFirst();
  m_undoStack.append(m_frames[m_currentFrame]);
  m_redoStack.clear();
}

void MobileStudioBridge::setActiveTool(const QString &tool) {
  if (m_activeTool == tool)
    return;
  m_activeTool = tool;
  emit activeToolChanged();
}

void MobileStudioBridge::setBrushColor(const QColor &color) {
  if (m_brushColor == color)
    return;
  m_brushColor = color;
  emit brushColorChanged();
}

void MobileStudioBridge::setBrushSize(qreal size) {
  const qreal clamped = qBound(2.0, size, 48.0);
  if (qFuzzyCompare(m_brushSize, clamped))
    return;
  m_brushSize = clamped;
  emit brushSizeChanged();
}

void MobileStudioBridge::setCurrentFrame(int frame) {
  if (m_frames.isEmpty())
    return;
  const int clamped = qBound(0, frame, m_frames.size() - 1);
  if (m_currentFrame == clamped)
    return;
  m_currentFrame = clamped;
  emit currentFrameChanged();
  emit canvasReset();
}

void MobileStudioBridge::setFps(int fps) {
  const int clamped = qBound(1, fps, 60);
  if (m_fps == clamped)
    return;
  m_fps = clamped;
  m_playTimer.setInterval(1000 / m_fps);
  emit fpsChanged();
}

void MobileStudioBridge::setOnionSkin(bool enabled) {
  if (m_onionSkin == enabled)
    return;
  m_onionSkin = enabled;
  emit onionSkinChanged();
  emit canvasReset();
}

void MobileStudioBridge::setPenOnly(bool enabled) {
  if (m_penOnly == enabled)
    return;
  m_penOnly = enabled;
  emit penOnlyChanged();
}

void MobileStudioBridge::beginStroke(qreal x, qreal y) {
  pushUndoSnapshot();
  m_stroking = true;
  m_lastPt = QPointF(x, y);
  appendPoint(x + 0.1, y + 0.1);
}

void MobileStudioBridge::appendPoint(qreal x, qreal y) {
  if (!m_stroking)
    return;
  const QPointF nextPt(x, y);
  const bool erasing = (m_activeTool == QStringLiteral("eraser"));
  const qreal width = erasing ? m_brushSize * 2.4 : m_brushSize;

  QPainter p(&m_frames[m_currentFrame]);
  p.setRenderHint(QPainter::Antialiasing, true);
  p.setCompositionMode(erasing ? QPainter::CompositionMode_Clear
                               : QPainter::CompositionMode_SourceOver);
  p.setPen(QPen(erasing ? Qt::transparent : m_brushColor, width,
                Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
  p.drawLine(m_lastPt, nextPt);
  p.end();

  const int pad = qCeil(width) + 2;
  const QRect dirty = QRectF(m_lastPt, nextPt).normalized().toAlignedRect()
                          .adjusted(-pad, -pad, pad, pad);
  m_lastPt = nextPt;
  emit canvasDirty(dirty);
}

void MobileStudioBridge::endStroke() {
  m_stroking = false;
}

void MobileStudioBridge::undo() {
  if (m_undoStack.isEmpty())
    return;
  m_redoStack.append(m_frames[m_currentFrame]);
  m_frames[m_currentFrame] = m_undoStack.takeLast();
  emit canvasReset();
}

void MobileStudioBridge::redo() {
  if (m_redoStack.isEmpty())
    return;
  m_undoStack.append(m_frames[m_currentFrame]);
  m_frames[m_currentFrame] = m_redoStack.takeLast();
  emit canvasReset();
}

void MobileStudioBridge::addFrame() {
  m_frames.insert(m_currentFrame + 1, makeBlankFrame());
  m_currentFrame += 1;
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
}

void MobileStudioBridge::togglePlay() {
  m_playing = !m_playing;
  if (m_playing)
    m_playTimer.start();
  else
    m_playTimer.stop();
  emit playingChanged();
}
EOF

cat << 'EOF' > toonz/sources/mobile/SheetItem.h
#pragma once

#include "MobileStudioBridge.h"
#include <QQuickPaintedItem>

class SheetItem : public QQuickPaintedItem {
  Q_OBJECT
  Q_PROPERTY(MobileStudioBridge *studio READ studio WRITE setStudio NOTIFY studioChanged)

public:
  explicit SheetItem(QQuickItem *parent = nullptr);

  MobileStudioBridge *studio() const { return m_studio; }
  void setStudio(MobileStudioBridge *studio);

  void paint(QPainter *painter) override;

signals:
  void studioChanged();

protected:
  void geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) override;

private:
  MobileStudioBridge *m_studio = nullptr;
};
EOF

cat << 'EOF' > toonz/sources/mobile/SheetItem.cpp
#include "SheetItem.h"

#include <QPainter>

SheetItem::SheetItem(QQuickItem *parent) : QQuickPaintedItem(parent) {
  setRenderTarget(QQuickPaintedItem::FramebufferObject);
  setOpaquePainting(true);
}

void SheetItem::setStudio(MobileStudioBridge *studio) {
  if (m_studio == studio)
    return;
  if (m_studio)
    disconnect(m_studio, nullptr, this, nullptr);
  m_studio = studio;
  if (m_studio) {
    m_studio->ensureSurfaceSize(QSize(qRound(width()), qRound(height())));
    connect(m_studio, &MobileStudioBridge::canvasDirty, this,
            [this](const QRect &rect) { update(rect); });
    connect(m_studio, &MobileStudioBridge::canvasReset, this,
            [this]() { update(); });
  }
  emit studioChanged();
  update();
}

void SheetItem::geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) {
  QQuickPaintedItem::geometryChange(newGeometry, oldGeometry);
  if (m_studio && newGeometry.size() != oldGeometry.size())
    m_studio->ensureSurfaceSize(newGeometry.size().toSize());
}

void SheetItem::paint(QPainter *painter) {
  painter->fillRect(boundingRect(), QColor(QStringLiteral("#FFFDF7")));
  if (!m_studio)
    return;
  if (const QImage *prev = m_studio->prevImage()) {
    painter->save();
    painter->setOpacity(0.22);
    painter->drawImage(0, 0, *prev);
    painter->restore();
  }
  painter->drawImage(0, 0, m_studio->currentImage());
}
EOF

cat << 'EOF' > toonz/sources/mobile/main.cpp
#include "MobileStudioBridge.h"
#include "SheetItem.h"

#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlEngine>
#include <QStandardPaths>

int main(int argc, char *argv[]) {
  qputenv("QT_QUICK_CONTROLS_STYLE", "Basic");
  QGuiApplication app(argc, argv);

  const QString stuffDir =
      QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/tahomastuff");
  QDir().mkpath(stuffDir);

  qmlRegisterType<SheetItem>("TahomaMobile", 1, 0, "SheetItem");

  MobileStudioBridge bridge;
  QQmlApplicationEngine engine;
  engine.rootContext()->setContextProperty(QStringLiteral("studio"), &bridge);
  engine.loadFromModule(QStringLiteral("TahomaMobile"), QStringLiteral("Main"));

  if (engine.rootObjects().isEmpty())
    return -1;
  return app.exec();
}
EOF

cat << 'EOF' > toonz/sources/mobile/Main.qml
import QtQuick
import QtQuick.Controls
import TahomaMobile 1.0

ApplicationWindow {
  id: root
  visible: true
  width: 412
  height: 915
  color: "#FFFDF7"
  title: "Tahoma2D Mobile"

  property bool stripOpen: false

  SheetItem {
    id: sheet
    anchors.fill: parent
    studio: studio

    MultiPointTouchArea {
      anchors.fill: parent
      minimumTouchPoints: 1
      maximumTouchPoints: 3
      onPressed: (points) => {
        if (points.length === 1)
          studio.beginStroke(points[0].x, points[0].y)
        else if (points.length === 2)
          studio.undo()
        else if (points.length === 3)
          studio.redo()
      }
      onUpdated: (points) => {
        if (points.length === 1)
          studio.appendPoint(points[0].x, points[0].y)
      }
      onReleased: (points) => {
        if (points.length === 1)
          studio.endStroke()
      }
    }
  }

  Rectangle {
    id: thumbPill
    height: 58
    width: pillRow.implicitWidth + 28
    radius: 29
    color: "#23212C"
    anchors.right: parent.right
    anchors.rightMargin: 18
    anchors.bottom: flipbookDrawer.top
    anchors.bottomMargin: 14

    Behavior on anchors.bottomMargin {
      SpringAnimation { spring: 4.5; damping: 0.35 }
    }

    Row {
      id: pillRow
      anchors.centerIn: parent
      spacing: 12

      Button {
        text: studio.activeTool === "brush" ? "Ink*" : "Ink"
        onClicked: studio.activeTool = "brush"
      }
      Button {
        text: studio.activeTool === "eraser" ? "Erase*" : "Erase"
        onClicked: studio.activeTool = "eraser"
      }
      Button {
        text: studio.onionSkin ? "Ghost*" : "Ghost"
        onClicked: studio.onionSkin = !studio.onionSkin
      }
      Button {
        text: studio.playing ? "Stop" : "Play"
        onClicked: studio.togglePlay()
      }
      Button {
        text: "F" + (studio.currentFrame + 1)
        onClicked: root.stripOpen = !root.stripOpen
      }
    }
  }

  Rectangle {
    id: flipbookDrawer
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: root.stripOpen ? 104 : 18
    color: "#F3EFE4"
    radius: 20

    Behavior on height {
      SpringAnimation { spring: 4.2; damping: 0.38 }
    }

    Row {
      anchors.centerIn: parent
      spacing: 10
      visible: root.stripOpen

      Repeater {
        model: studio.frameCount
        delegate: Rectangle {
          width: 58
          height: 70
          radius: 12
          color: index === studio.currentFrame ? "#FF6B4A" : "#FFFDF7"
          border.color: "#23212C"
          border.width: 2

          Text {
            anchors.centerIn: parent
            text: index + 1
            color: index === studio.currentFrame ? "#FFFDF7" : "#23212C"
            font.bold: true
          }

          MouseArea {
            anchors.fill: parent
            onClicked: studio.currentFrame = index
          }
        }
      }

      Button {
        text: "+"
        onClicked: studio.addFrame()
      }
    }
  }
}
EOF

cmake -S toonz/sources -B build-android-arm64 -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI=arm64-v8a \
  -DANDROID_PLATFORM=android-35 \
  -DANDROID_STL=c++_shared \
  -DCMAKE_SHARED_LINKER_FLAGS="-Wl,-z,max-page-size=16384" \
  -DCMAKE_MODULE_LINKER_FLAGS="-Wl,-z,max-page-size=16384" \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DWITH_CANON=OFF \
  -DWITH_GPHOTO2=OFF \
  -DWITH_WINTAB=OFF \
  -DTAHOMA_MOBILE_SHELL=ON \
  -DQT_PATH="$QT_ANDROID_ARM64" \
  -DBOOST_ROOT="$DEPS_ARM64/boost" \
  -DOpenCV_DIR="$DEPS_ARM64/opencv/sdk/native/jni"

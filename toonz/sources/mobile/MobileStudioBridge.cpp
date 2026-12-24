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

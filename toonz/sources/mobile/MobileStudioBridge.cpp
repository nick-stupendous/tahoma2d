#include "MobileStudioBridge.h"

#include <QDir>
#include <QPainter>
#include <QPainterPath>
#include <QStandardPaths>
#include <QtGlobal>
#include <QtMath>
#include <vector>

#ifdef TAHOMA_HAS_ENGINE
#include "tfilepath.h"
#include "tframeid.h"
#include "tpalette.h"
#include "tstroke.h"
#include "tvectorimage.h"
#include "toonz/levelset.h"
#include "toonz/toonzscene.h"
#include "toonz/txshcell.h"
#include "toonz/txsheet.h"
#include "toonz/txshleveltypes.h"
#include "toonz/txshsimplelevel.h"
#endif

MobileStudioBridge::MobileStudioBridge(QObject *parent) : QObject(parent) {
  const QString baseDir =
      QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/scenes");
  QDir().mkpath(baseDir);
  m_scenePath = baseDir + QStringLiteral("/mobile_sketch.tnz");

  m_frames.reserve(4);
  for (int i = 0; i < 4; ++i)
    m_frames.append(makeBlankFrame());

  initEngineScene();

  m_playTimer.setInterval(1000 / m_fps);
  connect(&m_playTimer, &QTimer::timeout, this, [this]() {
    if (m_frames.isEmpty())
      return;
    m_currentFrame = (m_currentFrame + 1) % m_frames.size();
    emit currentFrameChanged();
    emit canvasReset();
  });
}

MobileStudioBridge::~MobileStudioBridge() = default;

void MobileStudioBridge::initEngineScene() {
#ifdef TAHOMA_HAS_ENGINE
  m_scene = std::make_unique<ToonzScene>();
  TXshLevel *rawLevel = m_scene->createNewLevel(PLI_XSHLEVEL, L"Sketch");
  m_level = rawLevel ? rawLevel->getSimpleLevel() : nullptr;
  if (m_level) {
    m_level->setPath(TFilePath(m_scenePath.toStdWString()).withType("pli"));
    TXsheet *xsh = m_scene->getXsheet();
    for (int i = 0; i < m_frames.size(); ++i) {
      const TFrameId fid(i + 1);
      m_level->setFrame(fid, new TVectorImage());
      xsh->setCell(i, 0, TXshCell(m_level, fid));
    }
  }
#endif
}

void MobileStudioBridge::syncEngineFrameToImage(int frameIndex) {
#ifdef TAHOMA_HAS_ENGINE
  if (!m_level || frameIndex < 0 || frameIndex >= m_frames.size())
    return;
  TVectorImageP vi = m_level->getFrame(TFrameId(frameIndex + 1), false);
  QImage img = makeBlankFrame();
  if (vi) {
    QPainter p(&img);
    p.setRenderHint(QPainter::Antialiasing, true);
    const qreal cx = m_surfaceSize.width() * 0.5;
    const qreal cy = m_surfaceSize.height() * 0.5;
    for (UINT i = 0; i < vi->getStrokeCount(); ++i) {
      const TStroke *stroke = vi->getStroke(i);
      if (!stroke || stroke->getControlPointCount() == 0)
        continue;
      const int n = stroke->getControlPointCount();
      QPainterPath path;
      const TThickPoint p0 = stroke->getControlPoint(0);
      path.moveTo(cx + p0.x, cy - p0.y);
      for (int k = 1; k < n; ++k) {
        const TThickPoint pk = stroke->getControlPoint(k);
        path.lineTo(cx + pk.x, cy - pk.y);
      }
      const qreal w = qMax<qreal>(1.5, p0.thick);
      p.setPen(QPen(m_brushColor, w, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
      p.drawPath(path);
    }
  }
  m_frames[frameIndex] = std::move(img);
#else
  Q_UNUSED(frameIndex);
#endif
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
  m_activeStrokePts.clear();
  m_activeStrokePts.append(QPointF(x, y));
  m_lastPt = QPointF(x, y);
  appendPoint(x + 0.1, y + 0.1);
}

void MobileStudioBridge::appendPoint(qreal x, qreal y) {
  if (!m_stroking)
    return;
  const QPointF nextPt(x, y);
  m_activeStrokePts.append(nextPt);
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
  if (!m_stroking)
    return;
  m_stroking = false;

#ifdef TAHOMA_HAS_ENGINE
  if (m_level && m_activeTool != QStringLiteral("eraser") && !m_activeStrokePts.isEmpty()) {
    TVectorImageP vi = m_level->getFrame(TFrameId(m_currentFrame + 1), true);
    if (vi) {
      std::vector<TThickPoint> pts;
      pts.reserve(static_cast<size_t>(m_activeStrokePts.size()));
      const double cx = m_surfaceSize.width() * 0.5;
      const double cy = m_surfaceSize.height() * 0.5;
      for (const QPointF &pt : m_activeStrokePts)
        pts.emplace_back(pt.x() - cx, cy - pt.y(), m_brushSize);
      TStroke *stroke = TStroke::create(pts);
      stroke->setStyle(1);
      vi->addStroke(stroke);
      m_level->setDirtyFlag(true);
    }
  }
#endif
  m_activeStrokePts.clear();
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
  const int insertAt = m_currentFrame + 1;
  m_frames.insert(insertAt, makeBlankFrame());
#ifdef TAHOMA_HAS_ENGINE
  if (m_level && m_scene) {
    TXsheet *xsh = m_scene->getXsheet();
    xsh->insertCells(insertAt, 0);
    const TFrameId fid(m_frames.size());
    m_level->setFrame(fid, new TVectorImage());
    xsh->setCell(insertAt, 0, TXshCell(m_level, fid));
  }
#endif
  m_currentFrame = insertAt;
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

bool MobileStudioBridge::saveScene(const QString &tnzPath) {
  const QString target = tnzPath.isEmpty() ? m_scenePath : tnzPath;
  if (target.isEmpty())
    return false;
  if (target != m_scenePath) {
    m_scenePath = target;
    emit scenePathChanged();
  }
#ifdef TAHOMA_HAS_ENGINE
  if (!m_scene)
    return false;
  const TFilePath sceneFp(target.toStdWString());
  if (m_level) {
    m_level->setPath(sceneFp.withType("pli"));
    m_level->save();
  }
  m_scene->save(sceneFp);
  return true;
#else
  return m_frames[m_currentFrame].save(target + QStringLiteral(".png"));
#endif
}

bool MobileStudioBridge::loadScene(const QString &tnzPath) {
  if (tnzPath.isEmpty())
    return false;
#ifdef TAHOMA_HAS_ENGINE
  auto loaded = std::make_unique<ToonzScene>();
  loaded->load(TFilePath(tnzPath.toStdWString()));
  TXsheet *xsh = loaded->getXsheet();
  const int rows = qMax(1, xsh->getFrameCount());
  m_level = nullptr;
  m_frames.clear();
  m_frames.reserve(rows);
  for (int r = 0; r < rows; ++r) {
    const TXshCell cell = xsh->getCell(r, 0);
    if (!m_level && cell.getSimpleLevel())
      m_level = cell.getSimpleLevel();
    m_frames.append(makeBlankFrame());
  }
  m_scene = std::move(loaded);
  m_scenePath = tnzPath;
  m_currentFrame = 0;
  for (int r = 0; r < m_frames.size(); ++r)
    syncEngineFrameToImage(r);
  emit scenePathChanged();
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
  return true;
#else
  QImage img;
  if (!img.load(tnzPath + QStringLiteral(".png")))
    return false;
  m_frames[m_currentFrame] = img.convertToFormat(QImage::Format_ARGB32_Premultiplied);
  m_scenePath = tnzPath;
  emit scenePathChanged();
  emit canvasReset();
  return true;
#endif
}

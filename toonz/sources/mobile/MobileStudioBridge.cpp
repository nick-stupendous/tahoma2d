#include <QPointer>
#include <QThread>
#include <atomic>
#include <QTimer>
#include <QDateTime>
#include <QSet>
#include <QRegularExpression>
#include <algorithm>
#include <QHash>
#include <QJSEngine>
#include <QJSValue>
#ifdef __ANDROID__
#include <QJniObject>
#endif
#include <QDirIterator>
#include <QSettings>
#include <QFontDatabase>
#include <QVariantList>
#include <QPdfWriter>
#include <QJsonObject>
#include <QJsonDocument>
#include <QJsonArray>
#include <QUrl>
#include <QFileInfo>
#include <QFile>
#include <QDebug>
#include <QColor>
#include <QImage>
#include <QPoint>

#include <QQueue>


static void applyLocalDeform(QImage &img, const QString &tool,
                             const QPointF &prevPt, const QPointF &nextPt, qreal radius) {
  const int r = qBound(14, qRound(radius), 140);
  const QRect area = QRect(qRound(nextPt.x()) - r, qRound(nextPt.y()) - r, r * 2, r * 2)
                         .intersected(img.rect());
  if (area.isEmpty())
    return;
  const QImage src = img.copy();
  const QPointF delta = nextPt - prevPt;
  const qreal r2 = qreal(r * r);
  for (int y = area.top(); y <= area.bottom(); ++y) {
    for (int x = area.left(); x <= area.right(); ++x) {
      const qreal dx = x - nextPt.x();
      const qreal dy = y - nextPt.y();
      const qreal d2 = dx * dx + dy * dy;
      if (d2 >= r2)
        continue;
      const qreal falloff = 1.0 - (d2 / r2);
      qreal sx = x;
      qreal sy = y;
      if (tool == QStringLiteral("pinch")) {
        sx = x + dx * falloff * 0.25;
        sy = y + dy * falloff * 0.25;
      } else if (tool == QStringLiteral("pump")) {
        sx = x - dx * falloff * 0.25;
        sy = y - dy * falloff * 0.25;
      } else if (tool == QStringLiteral("magnet")) {
        sx = x - delta.x() * falloff;
        sy = y - delta.y() * falloff;
      } else if (tool == QStringLiteral("bender")) {
        sx = x - (dy / r) * delta.x() * falloff * 1.4;
        sy = y - (dx / r) * delta.y() * falloff * 1.4;
      } else if (tool == QStringLiteral("iron")) {
        const int ix = qBound(1, x, src.width() - 2);
        const int iy = qBound(1, y, src.height() - 2);
        const QColor c0 = src.pixelColor(ix, iy);
        const QColor c1 = src.pixelColor(ix - 1, iy);
        const QColor c2 = src.pixelColor(ix + 1, iy);
        const QColor c3 = src.pixelColor(ix, iy - 1);
        const QColor c4 = src.pixelColor(ix, iy + 1);
        img.setPixelColor(x, y, QColor(
            (c0.red() * 2 + c1.red() + c2.red() + c3.red() + c4.red()) / 6,
            (c0.green() * 2 + c1.green() + c2.green() + c3.green() + c4.green()) / 6,
            (c0.blue() * 2 + c1.blue() + c2.blue() + c3.blue() + c4.blue()) / 6,
            (c0.alpha() * 2 + c1.alpha() + c2.alpha() + c3.alpha() + c4.alpha()) / 6));
        continue;
      }
      const int ix = qBound(0, qRound(sx), src.width() - 1);
      const int iy = qBound(0, qRound(sy), src.height() - 1);
      img.setPixelColor(x, y, src.pixelColor(ix, iy));
    }
  }
}


static QPointF denormToFrame(const QImage &frame, qreal x, qreal y) {
  const qreal u = qBound<qreal>(0.0, x, 1.0);
  const qreal v = qBound<qreal>(0.0, y, 1.0);
  return QPointF(u * qMax(1, frame.width()), v * qMax(1, frame.height()));
}

static void floodFillImage(QImage &img, const QPoint &seed, const QColor &fillColor) {
  if (!img.rect().contains(seed))
    return;
  const QRgb target = img.pixel(seed);
  const QRgb replacement = fillColor.rgba();
  if (target == replacement)
    return;
  const int w = img.width();
  const int h = img.height();
  QQueue<QPoint> q;
  q.enqueue(seed);
  img.setPixel(seed, replacement);
  while (!q.isEmpty()) {
    const QPoint p = q.dequeue();
    const QPoint dirs[4] = {{p.x() + 1, p.y()}, {p.x() - 1, p.y()},
                            {p.x(), p.y() + 1}, {p.x(), p.y() - 1}};
    for (const QPoint &n : dirs) {
      if (n.x() >= 0 && n.x() < w && n.y() >= 0 && n.y() < h && img.pixel(n) == target) {
        img.setPixel(n, replacement);
        q.enqueue(n);
      }
    }
  }
}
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
  m_projectsRoot =
      QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/projects");
  m_currentProject = QStringLiteral("sandbox");
  for (const char *sub : {"scenes", "drawings", "extras", "palettes", "outputs"})
    QDir().mkpath(m_projectsRoot + QStringLiteral("/sandbox/") + QLatin1String(sub));
  m_scenePath = m_projectsRoot + QStringLiteral("/sandbox/scenes/untitled1.tnz");

  m_frames.reserve(4);
  for (int i = 0; i < 4; ++i)
    m_frames.append(makeBlankFrame());

  m_brushColor = QStringLiteral("#000000");
  if (m_brushSize < 4.0) m_brushSize = 6.0;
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
  if (size.width() < 16 || size.height() < 16)
    return;
  // Lock the backing sheet buffer once so room switches (2D <-> StopMotion <-> Timing)
  // never clear, crop, or shrink existing artwork when side panels resize the Viewer.
  if (m_surfaceSize.width() >= 64 && m_surfaceSize.height() >= 64)
    return;
  m_surfaceSize = QSize(1280, 720);
  for (QImage &frame : m_frames) {
    if (frame.size() != m_surfaceSize) {
      QImage resized(m_surfaceSize, QImage::Format_ARGB32_Premultiplied);
      resized.fill(Qt::transparent);
      if (!frame.isNull()) {
        QPainter p(&resized);
        p.setRenderHint(QPainter::SmoothPixmapTransform, true);
        p.drawImage(resized.rect(), frame);
        p.end();
      }
      frame = std::move(resized);
    }
  }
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

const QImage *MobileStudioBridge::nextImage() const {
  if (!m_onionSkin || m_currentFrame < 0 || m_currentFrame + 1 >= m_frames.size())
    return nullptr;
  return &m_frames[m_currentFrame + 1];
}

void MobileStudioBridge::pushUndoSnapshot() {
  constexpr int kMaxUndo = 12;
  if (m_undoStack.size() >= kMaxUndo)
    m_undoStack.removeFirst();
  m_undoStack.append(m_frames[m_currentFrame]);
  while (m_undoStack.size() > 20)
    m_undoStack.removeFirst();
  m_redoStack.clear();

  while (m_undoStack.size() > 20)
    m_undoStack.removeFirst();
  while (m_redoStack.size() > 20)
    m_redoStack.removeFirst();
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
  if (m_activeTool.contains(QStringLiteral("type"), Qt::CaseInsensitive) ||
      m_activeTool.contains(QStringLiteral("text"), Qt::CaseInsensitive) ||
      m_activeTool.contains(QStringLiteral("select"), Qt::CaseInsensitive))
    return;

  if (!m_frames.isEmpty()) {
    const QPointF mapped = denormToFrame(m_frames[m_currentFrame], x, y);
    x = mapped.x();
    y = mapped.y();
  }
  if (m_frames.isEmpty())
    return;

  if (m_activeTool == QStringLiteral("rgbpicker") ||
      m_activeTool == QStringLiteral("stylepicker")) {
    const QPoint pt(qBound(0, qRound(x), m_frames[m_currentFrame].width() - 1),
                    qBound(0, qRound(y), m_frames[m_currentFrame].height() - 1));
    const QColor picked = m_frames[m_currentFrame].pixelColor(pt);
    if (picked.alpha() > 0) {
      m_brushColor = picked;
      emit brushColorChanged();
    }
    return;
  }

  if (m_activeTool == QStringLiteral("hand") ||
      m_activeTool == QStringLiteral("zoom") ||
      m_activeTool == QStringLiteral("rotate")) {
    m_stroking = false;
    return;
  }

  pushUndoSnapshot();

  if (m_activeTool == QStringLiteral("type")) {
    m_stroking = false;
    return;
  }

  if (m_activeTool == QStringLiteral("fill")) {
    floodFillImage(m_frames[m_currentFrame], QPoint(qRound(x), qRound(y)), m_brushColor);
    emit canvasReset();
    return;
  }

  m_stroking = true;
  m_activeStrokePts.clear();
  m_activeStrokePts.append(QPointF(x, y));
  m_activeStrokePts.clear();
  m_lastPt = QPointF(x, y);
  m_activeStrokePts.append(m_lastPt);
  if (m_activeTool == QStringLiteral("brush") ||
      m_activeTool == QStringLiteral("paintbrush") ||
      m_activeTool == QStringLiteral("eraser")) {
  }
}

void MobileStudioBridge::appendPoint(qreal x, qreal y) {
  if (!m_stroking || m_frames.isEmpty())
    return;
  if (m_activeTool.contains(QStringLiteral("fill"), Qt::CaseInsensitive))
    return;
  if (m_activeTool.contains(QStringLiteral("type"), Qt::CaseInsensitive) ||
      m_activeTool.contains(QStringLiteral("text"), Qt::CaseInsensitive) ||
      m_activeTool.contains(QStringLiteral("select"), Qt::CaseInsensitive))
    return;
  if (qHypot(x - m_lastPt.x(), y - m_lastPt.y()) < 0.0012)
    return;
  if (!m_frames.isEmpty()) {
    const QPointF mapped = denormToFrame(m_frames[m_currentFrame], x, y);
    x = mapped.x();
    y = mapped.y();
  }
  if (!m_stroking || m_frames.isEmpty())
    return;
  const QPointF rawPt(x, y);
  const qreal smoothFactor = qBound<qreal>(0.0, m_brushSmooth / 220.0, 0.40);
  const QPointF nextPt = (m_activeStrokePts.size() >= 1 && smoothFactor > 0.0)
      ? (m_activeStrokePts.last() * smoothFactor + rawPt * (1.0 - smoothFactor))
      : rawPt;
  m_activeStrokePts.append(nextPt);
  const QPointF startPt = m_activeStrokePts.first();
  const bool erasing = (m_activeTool == QStringLiteral("eraser"));
  const qreal baseWidth = erasing
      ? m_brushSize * 2.2
      : (m_activeTool == QStringLiteral("paintbrush") ? m_brushSize * 1.65 : m_brushSize);
  const qreal bufWidth = qMax<qreal>(1.5, baseWidth * 1.45);

  QColor drawCol = m_brushColor;
  if (drawCol.alpha() == 0)
    drawCol = QColor(QStringLiteral("#1E1B24"));
  const qreal hardnessAlpha = 0.35 + 0.65 * (m_brushHardness / 100.0);
  const qreal opacityAlpha = qBound<qreal>(0.0, m_brushOpacityMax / 100.0, 1.0);
  drawCol.setAlphaF(qBound<qreal>(0.05, hardnessAlpha * opacityAlpha, 1.0));

  if (m_activeTool == QStringLiteral("pinch") ||
      m_activeTool == QStringLiteral("pump") ||
      m_activeTool == QStringLiteral("magnet") ||
      m_activeTool == QStringLiteral("bender") ||
      m_activeTool == QStringLiteral("iron")) {
    applyLocalDeform(m_frames[m_currentFrame], m_activeTool, m_lastPt, nextPt, m_brushSize * 6.0);
    m_lastPt = nextPt;
    const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();
  const bool erasingNow = m_activeTool.contains(QStringLiteral("eras"), Qt::CaseInsensitive);
  if (erasingNow && (nowMs - m_lastEmitMs >= 16)) {
    m_lastEmitMs = nowMs;
    emit canvasReset();
  }
    return;
  }

  if (m_activeTool == QStringLiteral("tape") ||
      m_activeTool == QStringLiteral("line") ||
      m_activeTool == QStringLiteral("rect") ||
      m_activeTool == QStringLiteral("ellipse") ||
      m_activeTool == QStringLiteral("ruler") ||
      m_activeTool == QStringLiteral("cutter") ||
      m_activeTool == QStringLiteral("selection") ||
      m_activeTool == QStringLiteral("controlpoint") ||
      m_activeTool == QStringLiteral("skeleton") ||
      m_activeTool == QStringLiteral("plastic") ||
      m_activeTool == QStringLiteral("hook") ||
      m_activeTool == QStringLiteral("animate")) {
    if (!m_undoStack.isEmpty())
      m_frames[m_currentFrame] = m_undoStack.last();
    QPainter sp(&m_frames[m_currentFrame]);
    sp.setRenderHint(QPainter::Antialiasing, true);
    const QRectF box = QRectF(startPt, nextPt).normalized();
    if (m_activeTool == QStringLiteral("ruler")) {
      sp.setPen(QPen(QColor(78, 127, 184, 220), 2.0, Qt::DashLine));
      sp.drawLine(startPt, nextPt);
    } else if (m_activeTool == QStringLiteral("cutter") ||
               m_activeTool == QStringLiteral("selection") ||
               m_activeTool == QStringLiteral("controlpoint")) {
      sp.setPen(QPen(QColor(78, 127, 184, 220), 1.5, Qt::DashLine));
      sp.drawRect(box);
    } else if (m_activeTool == QStringLiteral("skeleton") ||
               m_activeTool == QStringLiteral("plastic") ||
               m_activeTool == QStringLiteral("hook") ||
               m_activeTool == QStringLiteral("animate")) {
      sp.setPen(QPen(QColor(196, 122, 183, 230), 2.0, Qt::SolidLine));
      sp.drawLine(startPt, nextPt);
      sp.setBrush(QColor(156, 79, 142, 220));
      sp.drawEllipse(startPt, 5.0, 5.0);
      sp.drawEllipse(nextPt, 5.0, 5.0);
    } else if (m_activeTool == QStringLiteral("tape")) {
      sp.setPen(QPen(drawCol, qMax<qreal>(1.5, bufWidth * 0.65),
                     Qt::SolidLine, Qt::FlatCap, Qt::MiterJoin));
      sp.drawLine(startPt, nextPt);
    } else {
      sp.setPen(QPen(drawCol, bufWidth, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
      if (m_activeTool == QStringLiteral("line"))
        sp.drawLine(startPt, nextPt);
      else if (m_activeTool == QStringLiteral("rect"))
        sp.drawRect(box);
      else
        sp.drawEllipse(box);
    }
    sp.end();
    m_lastPt = nextPt;
    emit canvasReset();
    return;
  }

  if (m_activeTool != QStringLiteral("brush") &&
      m_activeTool != QStringLiteral("paintbrush") &&
      !erasing) {
    return;
  }

  QPainter p(&m_frames[m_currentFrame]);
  p.setRenderHint(QPainter::Antialiasing, true);
  if (erasing)
    p.setCompositionMode(QPainter::CompositionMode_Clear);
  else if (m_lockAlpha)
    p.setCompositionMode(QPainter::CompositionMode_SourceAtop);
  else if (m_paintBehind)
    p.setCompositionMode(QPainter::CompositionMode_DestinationOver);
  else
    p.setCompositionMode(QPainter::CompositionMode_SourceOver);

  p.setPen(QPen(erasing ? Qt::transparent : drawCol, bufWidth,
                Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
  p.drawLine(m_lastPt, nextPt);
  if (m_symmetryEnabled) {
    const qreal w = m_frames[m_currentFrame].width();
    p.drawLine(QPointF(w - m_lastPt.x(), m_lastPt.y()), QPointF(w - nextPt.x(), nextPt.y()));
  }
  p.end();

  m_lastPt = nextPt;
  emit canvasReset();
}

void MobileStudioBridge::endStroke() {
  m_lastEmitMs = QDateTime::currentMSecsSinceEpoch();
  if (!m_stroking)
    return;
  m_stroking = false;

  if (!m_frames.isEmpty() && m_activeStrokePts.size() >= 2) {
    const QPointF startPt = m_activeStrokePts.first();
    const QPointF endPt = m_activeStrokePts.last();
    if ((m_activeTool == QStringLiteral("ruler") ||
         m_activeTool == QStringLiteral("selection") ||
         m_activeTool == QStringLiteral("controlpoint")) &&
        !m_undoStack.isEmpty()) {
      m_frames[m_currentFrame] = m_undoStack.takeLast();
      emit canvasReset();
      m_activeStrokePts.clear();
      return;
    }
    if (m_activeTool == QStringLiteral("cutter") && !m_undoStack.isEmpty()) {
      m_frames[m_currentFrame] = m_undoStack.last();
      QPainter cp(&m_frames[m_currentFrame]);
      cp.setCompositionMode(QPainter::CompositionMode_Clear);
      cp.fillRect(QRectF(startPt, endPt).normalized(), Qt::transparent);
      cp.end();
      emit canvasReset();
      m_activeStrokePts.clear();
      return;
    }
  }

#ifdef TAHOMA_HAS_ENGINE
  if (m_level &&
      (m_activeTool == QStringLiteral("brush") ||
       m_activeTool == QStringLiteral("paintbrush")) &&
      !m_activeStrokePts.isEmpty()) {
    TVectorImageP vi = m_level->getFrame(TFrameId(m_currentFrame + 1), true);
    if (vi) {
      std::vector<TThickPoint> pts;
      pts.reserve(static_cast<size_t>(m_activeStrokePts.size()));
      const double cx = m_surfaceSize.width() * 0.5;
      const double cy = m_surfaceSize.height() * 0.5;
      for (const QPointF &pt : m_activeStrokePts)
        pts.emplace_back(pt.x() - cx, cy - pt.y(), m_brushSize);
      TStroke *stroke = new TStroke(pts);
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
  while (m_undoStack.size() > 20)
    m_undoStack.removeFirst();
  m_frames[m_currentFrame] = m_redoStack.takeLast();
  emit canvasReset();
}

void MobileStudioBridge::addFrame() {
  const int insertAt = qBound(0, m_currentFrame + 1, m_frames.size());
  m_frames.insert(insertAt, makeBlankFrame());
  m_currentFrame = insertAt;
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
}

void MobileStudioBridge::togglePlay() {
  m_playing = !m_playing;
  m_playTimer.stop();
  emit playingChanged();
}


static void mirrorSavedFileToPreferredFolder(const QString &localPath, const QString &subdir) {
#ifdef Q_OS_ANDROID
  if (localPath.isEmpty() || !QFileInfo::exists(localPath))
    return;
  QJniObject jSrc = QJniObject::fromString(localPath);
  QJniObject jSub = QJniObject::fromString(subdir);
  QJniObject jMime = QJniObject::fromString(QStringLiteral("application/octet-stream"));
  QJniObject::callStaticMethod<jboolean>(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "writeFileToPreferredTree",
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Z",
      jSrc.object<jstring>(), jSub.object<jstring>(), jMime.object<jstring>());
#else
  Q_UNUSED(localPath);
  Q_UNUSED(subdir);
#endif
}

static std::atomic_bool g_saveInFlight{false};

bool MobileStudioBridge::saveScene(const QString &tnzPath) {
  if (m_stroking)
    endStroke();

  const QString projDir = currentProjectDir();
  const QString scenesDir = projDir + QStringLiteral("/scenes");
  const QString extrasDir = projDir + QStringLiteral("/extras");
  QDir().mkpath(scenesDir);
  QDir().mkpath(extrasDir);

  if (m_scenePath.isEmpty())
    m_scenePath = scenesDir + QStringLiteral("/untitled1.tnz");

  const QString scenePathCopy = m_scenePath;
  const QString importedName = QFileInfo(scenePathCopy).fileName();
  const QString canonicalScene =
      importedName.endsWith(QStringLiteral(".tnz"), Qt::CaseInsensitive)
          ? (scenesDir + QLatin1Char('/') + importedName)
          : (scenesDir + QStringLiteral("/untitled1.tnz"));

  // Update QSettings immediately so Startup & Recent reflect the save right away
  {
    QSettings st;
    QStringList savedList = st.value(QStringLiteral("savedScenes")).toStringList();
    const QString targetKey = QFileInfo(canonicalScene).fileName().toLower();
    for (int si = savedList.size() - 1; si >= 0; --si) {
      if (QFileInfo(savedList[si]).fileName().toLower() == targetKey)
        savedList.removeAt(si);
    }
    savedList.prepend(canonicalScene);
    while (savedList.size() > 20)
      savedList.removeLast();
    QStringList unsaved = st.value(QStringLiteral("openedRecentScenes")).toStringList();
    unsaved.removeAll(canonicalScene);
    unsaved.removeAll(scenePathCopy);
    st.setValue(QStringLiteral("savedScenes"), savedList);
    st.setValue(QStringLiteral("openedRecentScenes"), unsaved);
    st.setValue(QStringLiteral("lastSavedScenePath"), canonicalScene);
  }

  if (g_saveInFlight.exchange(true))
    return true;

  // Deep-copy only non-null frames onto a pure-C++ worker thread (no JNI off UI thread)
  QVector<QImage> framesSnapshot;
  framesSnapshot.reserve(m_frames.size());
  for (const QImage &img : m_frames)
    framesSnapshot.append(img.isNull() ? QImage() : img.copy());
  const int fpsCopy = qBound(1, m_fps, 120);
  const QString besideExtras =
      QFileInfo(QFileInfo(scenePathCopy).absolutePath()).absolutePath() + QStringLiteral("/extras");

  QPointer<MobileStudioBridge> self(this);
  auto *worker = QThread::create([self, framesSnapshot, fpsCopy, extrasDir, besideExtras, scenePathCopy, canonicalScene]() {
    QDir().mkpath(extrasDir);
    if (besideExtras != extrasDir)
      QDir().mkpath(besideExtras);

    const QString lvlName = QStringLiteral("A");
    QString cellsXml;
    for (int i = 0; i < framesSnapshot.size(); ++i) {
      const int fid = i + 1;
      const QString fname = QStringLiteral("%1.%2.png")
                                .arg(lvlName)
                                .arg(fid, 4, 10, QLatin1Char('0'));
      const QString localPng = extrasDir + QLatin1Char('/') + fname;
      if (!framesSnapshot[i].isNull()) {
        const QImage rgba = (framesSnapshot[i].format() == QImage::Format_RGBA8888)
                                ? framesSnapshot[i]
                                : framesSnapshot[i].convertToFormat(QImage::Format_RGBA8888);
        rgba.save(localPng, "PNG", 95);
        if (besideExtras != extrasDir) {
          const QString dupPng = besideExtras + QLatin1Char('/') + fname;
          QFile::remove(dupPng);
          QFile::copy(localPng, dupPng);
        }
      }
      cellsXml += QStringLiteral(
          "          <cell>\n"
          "            %1 1 <level id='1'/>%2 0\n"
          "          </cell>\n")
          .arg(i)
          .arg(fid, 4, 10, QLatin1Char('0'));
    }

    const QString tnzXml = QStringLiteral(
        "<tnz framecount=\"%1\" version=\"71.1\">\n"
        "  <properties>\n"
        "    <frameRate>%2</frameRate>\n"
        "  </properties>\n"
        "  <levelSet>\n"
        "    <levels>\n"
        "      <level id='1'>\n"
        "        %3\n"
        "        <info dpix=\"120.000000\" dpiy=\"120.000000\"/>\n"
        "        <path>\n"
        "          \"+extras/%3..png\"\n"
        "        </path>\n"
        "      </level>\n"
        "    </levels>\n"
        "  </levelSet>\n"
        "  <xsheet>\n"
        "    <columns>\n"
        "      <levelColumn id='2'>\n"
        "        <cells>\n"
        "%4"
        "        </cells>\n"
        "      </levelColumn>\n"
        "    </columns>\n"
        "  </xsheet>\n"
        "</tnz>\n")
        .arg(qMax(1, int(framesSnapshot.size())))
        .arg(fpsCopy)
        .arg(lvlName)
        .arg(cellsXml);

    for (const QString &dst : {scenePathCopy, canonicalScene}) {
      QFile out(dst);
      if (out.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        out.write(tnzXml.toUtf8());
        out.close();
      }
    }

    g_saveInFlight.store(false);
    if (self) {
      QTimer::singleShot(150, self.data(), [canonicalScene]() {
        mirrorSavedFileToPreferredFolder(canonicalScene, QStringLiteral("scenes"));
      });
    }
  });
  QObject::connect(worker, &QThread::finished, worker, &QObject::deleteLater);
  worker->start();
  return true;
}


static QString preferredUserFolder() {
#ifdef Q_OS_ANDROID
  QJniObject jPref = QJniObject::getStaticObjectField(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "preferredFolderPath", "Ljava/lang/String;");
  if (jPref.isValid()) {
    const QString p = jPref.toString().trimmed();
    if (!p.isEmpty())
      return p;
  }
#endif
  return QString();
}

bool MobileStudioBridge::loadScene(const QString &tnzPath) {
  QString path = tnzPath.trimmed();
  if (path.startsWith(QStringLiteral("file://")))
    path = QUrl(path).toLocalFile();
  if (path.isEmpty() || !QFileInfo::exists(path))
    return false;

  m_scenePath = path;
  {
    QSettings st;
    QStringList unsaved = st.value(QStringLiteral("openedRecentScenes")).toStringList();
    unsaved.removeAll(path);
    unsaved.prepend(path);
    while (unsaved.size() > 20)
      unsaved.removeLast();
    st.setValue(QStringLiteral("openedRecentScenes"), unsaved);
    st.sync();
  }
  QString xmlText;
  QFile tnzFile(path);
  if (tnzFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
    xmlText = QString::fromUtf8(tnzFile.readAll());
    tnzFile.close();
  }

  // Extract FPS from Tahoma2D / OpenToonz XML (<frameRate>24</frameRate> or <fps>24</fps>)
  QRegularExpression fpsRe(
      QStringLiteral("<(?:frameRate|fps)>\\s*([0-9]+(?:\\.[0-9]+)?)\\s*</(?:frameRate|fps)>"),
      QRegularExpression::CaseInsensitiveOption);
  const QRegularExpressionMatch fpsMatch = fpsRe.match(xmlText);
  if (fpsMatch.hasMatch()) {
    const int parsedFps = qRound(fpsMatch.captured(1).toDouble());
    if (parsedFps >= 1 && parsedFps <= 120)
      m_fps = parsedFps;
  }

  // Index raster drawings under the .tnz folder, synced_tree (preferred SAF folder), and imported/
  const QString appData = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
  const QStringList searchRoots = {
      currentProjectDir() + QStringLiteral("/extras"),
      QFileInfo(path).absolutePath(),
      QFileInfo(QFileInfo(path).absolutePath()).absolutePath(),
      preferredUserFolder(),
      preferredUserFolder().isEmpty() ? QString() : (preferredUserFolder() + QStringLiteral("/extras")),
      QFileInfo(QFileInfo(path).absolutePath()).absolutePath() + QStringLiteral("/extras"),
      QStringLiteral("/sdcard/jack/extras"),
      QStringLiteral("/sdcard/Tahoma2d/extras"),
      appData + QStringLiteral("/synced_tree"),
      appData + QStringLiteral("/synced_tree/extras"),
      appData + QStringLiteral("/imported"),
  };
  const QStringList imgFilters = {
      QStringLiteral("*.png"), QStringLiteral("*.jpg"),
      QStringLiteral("*.jpeg"), QStringLiteral("*.webp"),
      QStringLiteral("*.bmp"), QStringLiteral("*.tif"),
  };

  QHash<QString, QString> byName;
  QStringList fallbackImages;
  for (const QString &rootDir : searchRoots) {
    if (rootDir.isEmpty() || !QDir(rootDir).exists())
      continue;
    QDirIterator it(rootDir, imgFilters, QDir::Files, QDirIterator::Subdirectories);
    while (it.hasNext()) {
      const QString fp = it.next();
      const QString lowerName = QFileInfo(fp).fileName().toLower();
      if (!byName.contains(lowerName))
        byName.insert(lowerName, fp);
      if (!lowerName.contains(QStringLiteral("screenshot")) && !fallbackImages.contains(fp))
        fallbackImages.append(fp);
    }
  }
  std::sort(fallbackImages.begin(), fallbackImages.end());

  // Collect image filenames explicitly referenced inside the .tnz XML
  QStringList matchedPaths;
  QRegularExpression refRe(
      QStringLiteral("([A-Za-z0-9_.\\- ]+\\.(?:png|jpg|jpeg|webp|bmp|tif))"),
      QRegularExpression::CaseInsensitiveOption);
  auto itRef = refRe.globalMatch(xmlText);
  QSet<QString> seen;
  while (itRef.hasNext()) {
    const QString fname = QFileInfo(itRef.next().captured(1).trimmed()).fileName().toLower();
    if (byName.contains(fname) && !seen.contains(fname)) {
      seen.insert(fname);
      matchedPaths.append(byName.value(fname));
    }
  }

  // Also check numbered level prefixes referenced via <path>...</path> (e.g. A.tlv / anim.0001.png)
  if (matchedPaths.isEmpty()) {
    QRegularExpression lvlRe(
        QStringLiteral("<path>\\s*([^<]+)\\s*</path>"),
        QRegularExpression::CaseInsensitiveOption);
    auto itLvl = lvlRe.globalMatch(xmlText);
    while (itLvl.hasNext()) {
      const QString stem = QFileInfo(itLvl.next().captured(1).trimmed()).baseName().toLower();
      if (stem.isEmpty())
        continue;
      for (const QString &fp : fallbackImages) {
        if (QFileInfo(fp).fileName().toLower().startsWith(stem) && !matchedPaths.contains(fp))
          matchedPaths.append(fp);
      }
    }
  }

  // Keep matchedPaths strictly scoped to files referenced by this .tnz (never pull unrelated images)

  // 1. Map each <level id='N'> or id="N" (with multiline <path>) to its numbered image files
  QHash<QString, QHash<int, QString>> levelDrawings;
  QRegularExpression numRe(QStringLiteral("([0-9]+)(?=\\.[A-Za-z0-9]+$)"));
  QRegularExpression levelBlockRe(
      QStringLiteral("<level\\b[^>]*id=['\"]([^'\"]+)['\"][^>]*>(.*?)</level>"),
      QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption);
  QRegularExpression pathTagRe(
      QStringLiteral("<path>\\s*([^<]+?)\\s*</path>"),
      QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption);

  auto lvlIt = levelBlockRe.globalMatch(xmlText);
  while (lvlIt.hasNext()) {
    const QRegularExpressionMatch lm = lvlIt.next();
    const QString lvlId = lm.captured(1).trimmed();
    const QRegularExpressionMatch pm = pathTagRe.match(lm.captured(2));
    if (!pm.hasMatch())
      continue;
    QString rawPath = pm.captured(1).trimmed();
    rawPath.remove(QLatin1Char('"'));
    rawPath.remove(QLatin1Char('\''));
    rawPath.replace(QLatin1Char('\\'), QLatin1Char('/'));
    QString rawStem = QFileInfo(rawPath).completeBaseName().toLower();
    rawStem.remove(QRegularExpression(QStringLiteral("[._-]+$")));
    if (rawStem.isEmpty())
      continue;
    QRegularExpression seqRe(
        QStringLiteral("^%1[._-]?([0-9]+)\\.(?:png|jpg|jpeg|webp|bmp|tif)$")
            .arg(QRegularExpression::escape(rawStem)),
        QRegularExpression::CaseInsensitiveOption);
    QHash<int, QString> framesForLevel;
    for (const QString &fp : fallbackImages) {
      const QString fn = QFileInfo(fp).fileName().toLower();
      const QRegularExpressionMatch sm = seqRe.match(fn);
      if (!sm.hasMatch())
        continue;
      const int fid = sm.captured(1).toInt();
      if (fid > 0 && !framesForLevel.contains(fid))
        framesForLevel.insert(fid, fp);
    }
    if (!framesForLevel.isEmpty())
      levelDrawings.insert(lvlId, framesForLevel);
  }

  // 2. Parse each <levelColumn> using Tahoma2D's exact format:
  //    <cell>\n  startRow duration <level id='10'/>0001 0\n</cell>
  struct CellSpan {
    int r0 = 0;
    int r1 = 0;
    QString lvlId;
    int fid = 1;
    int step = 1;
  };
  QVector<QVector<CellSpan>> columns;
  int maxRowCount = 0;

  QRegularExpression colRe(
      QStringLiteral("<levelColumn\\b[^>]*>(.*?)</levelColumn>"),
      QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption);
  QRegularExpression cellRe(
      QStringLiteral("<cell>\\s*([0-9]+)\\s+([0-9]+)\\s+<level\\s+id=['\"]([^'\"]+)['\"]\\s*/>\\s*([0-9-]+)(?:\\s+([0-9]+))?\\s*</cell>"),
      QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption);

  auto colIt = colRe.globalMatch(xmlText);
  while (colIt.hasNext()) {
    const QString colBody = colIt.next().captured(1);
    QVector<CellSpan> spans;
    auto cIt = cellRe.globalMatch(colBody);
    while (cIt.hasNext()) {
      const QRegularExpressionMatch cm = cIt.next();
      const int startRow = qBound(0, cm.captured(1).toInt(), 499);
      const int duration = qMax(1, cm.captured(2).toInt());
      CellSpan sp;
      sp.r0 = startRow;
      sp.r1 = qBound(startRow, startRow + duration - 1, 499);
      sp.lvlId = cm.captured(3).trimmed();
      sp.fid = cm.captured(4).toInt();
      const int inc = cm.captured(5).isEmpty() ? 0 : cm.captured(5).toInt();
      sp.step = (inc > 0) ? inc : 999999; // inc=0 holds the exact drawing (e.g. 0001) across duration
      spans.append(sp);
      maxRowCount = qMax(maxRowCount, sp.r1 + 1);
    }
    if (!spans.isEmpty())
      columns.append(spans);
  }

  // 3. Parse Camera1 pegbar keyframes (x, y, scale) with linear interpolation
  auto parseCamKeys = [&](const QString &channelTag, double defaultVal) -> QVector<QPair<int, double>> {
    QVector<QPair<int, double>> keys;
    QRegularExpression pegRe(
        QStringLiteral("<pegbar\\b[^>]*id=\"Camera1\"[^>]*>(.*?)</pegbar>"),
        QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption);
    const QRegularExpressionMatch pm = pegRe.match(xmlText);
    if (!pm.hasMatch())
      return keys;
    QRegularExpression chRe(
        QStringLiteral("<%1>(.*?)</%1>").arg(channelTag),
        QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption);
    const QRegularExpressionMatch cm = chRe.match(pm.captured(1));
    if (!cm.hasMatch())
      return keys;
    QRegularExpression kfRe(QStringLiteral("<L>\\s*([0-9]+)\\s+([-0-9.eE]+)"));
    auto ki = kfRe.globalMatch(cm.captured(1));
    while (ki.hasNext()) {
      const QRegularExpressionMatch km = ki.next();
      keys.append(qMakePair(km.captured(1).toInt(), km.captured(2).toDouble()));
    }
    if (keys.isEmpty()) {
      QRegularExpression defRe(QStringLiteral("<default>\\s*([-0-9.eE]+)"));
      const QRegularExpressionMatch dm = defRe.match(cm.captured(1));
      if (dm.hasMatch())
        keys.append(qMakePair(0, dm.captured(1).toDouble()));
      else
        keys.append(qMakePair(0, defaultVal));
    }
    std::sort(keys.begin(), keys.end(),
              [](const auto &a, const auto &b) { return a.first < b.first; });
    return keys;
  };

  auto evalKeys = [](const QVector<QPair<int, double>> &keys, int frame, double fallback) -> double {
    if (keys.isEmpty())
      return fallback;
    if (frame <= keys.first().first)
      return keys.first().second;
    if (frame >= keys.last().first)
      return keys.last().second;
    for (int i = 0; i + 1 < keys.size(); ++i) {
      if (frame >= keys[i].first && frame <= keys[i + 1].first) {
        const int span = qMax(1, keys[i + 1].first - keys[i].first);
        const double t = double(frame - keys[i].first) / span;
        return keys[i].second + (keys[i + 1].second - keys[i].second) * t;
      }
    }
    return fallback;
  };

  const auto camXKeys = parseCamKeys(QStringLiteral("x"), 0.0);
  const auto camYKeys = parseCamKeys(QStringLiteral("y"), 0.0);
  const auto camScaleKeys = parseCamKeys(QStringLiteral("scale"), 1.0);

  QHash<QString, QImage> imgCache;
  auto loadImgCached = [&](const QString &fp) -> QImage {
    if (fp.isEmpty())
      return QImage();
    if (!imgCache.contains(fp)) {
      QImage im(fp);
      if (!im.isNull() && im.format() != QImage::Format_ARGB32_Premultiplied)
        im = im.convertToFormat(QImage::Format_ARGB32_Premultiplied);
      imgCache.insert(fp, im);
    }
    return imgCache.value(fp);
  };

  QVector<QImage> loadedFrames;
  if (!columns.isEmpty() && maxRowCount > 0) {
    const int totalRows = qMin(500, maxRowCount);
    for (int row = 0; row < totalRows; ++row) {
      QImage canvas(1280, 720, QImage::Format_ARGB32_Premultiplied);
      canvas.fill(Qt::transparent);
      QPainter p(&canvas);
      p.setRenderHint(QPainter::SmoothPixmapTransform, true);

      const double cx = evalKeys(camXKeys, row, 0.0);
      const double cy = evalKeys(camYKeys, row, 0.0);
      const double sc = qBound(0.1, evalKeys(camScaleKeys, row, 1.0), 8.0);
      p.translate(canvas.width() * 0.5 - cx * 12.0, canvas.height() * 0.5 + cy * 12.0);
      p.scale(1.0 / sc, 1.0 / sc);
      p.translate(-canvas.width() * 0.5, -canvas.height() * 0.5);

      for (const auto &colSpans : columns) {
        for (const CellSpan &sp : colSpans) {
          if (row < sp.r0 || row > sp.r1 || sp.fid <= 0)
            continue;
          const int stepIdx = (row - sp.r0) / sp.step;
          const int wantedFid = sp.fid + stepIdx;
          const auto &map = levelDrawings.value(sp.lvlId);
          const QString fp = map.contains(wantedFid) ? map.value(wantedFid) : map.value(sp.fid);
          const QImage raw = loadImgCached(fp);
          if (raw.isNull())
            continue;
          const QSize fitted = raw.size().scaled(canvas.size(), Qt::KeepAspectRatio);
          p.drawImage(QRect((canvas.width() - fitted.width()) / 2,
                            (canvas.height() - fitted.height()) / 2,
                            fitted.width(), fitted.height()),
                      raw);
          break;
        }
      }
      p.end();
      loadedFrames.append(canvas);
    }
  } else {
    for (const QString &imgPath : matchedPaths) {
      if (loadedFrames.size() >= 500)
        break;
      const QImage raw = loadImgCached(imgPath);
      if (raw.isNull())
        continue;
      QImage canvas(1280, 720, QImage::Format_ARGB32_Premultiplied);
      canvas.fill(Qt::transparent);
      const QSize fitted = raw.size().scaled(canvas.size(), Qt::KeepAspectRatio);
      QPainter p(&canvas);
      p.setRenderHint(QPainter::SmoothPixmapTransform, true);
      p.drawImage(QRect((canvas.width() - fitted.width()) / 2,
                        (canvas.height() - fitted.height()) / 2,
                        fitted.width(), fitted.height()),
                  raw);
      p.end();
      loadedFrames.append(canvas);
    }
  }

  if (loadedFrames.isEmpty()) {
    int targetCount = 1;
    QRegularExpression fcRe(
        QStringLiteral("<(?:framecount|frames)>\\s*([0-9]+)\\s*</(?:framecount|frames)>"),
        QRegularExpression::CaseInsensitiveOption);
    const QRegularExpressionMatch fcMatch = fcRe.match(xmlText);
    if (fcMatch.hasMatch())
      targetCount = qBound(1, fcMatch.captured(1).toInt(), 500);
    for (int i = 0; i < targetCount; ++i) {
      QImage blank(1280, 720, QImage::Format_ARGB32_Premultiplied);
      blank.fill(Qt::transparent);
      loadedFrames.append(blank);
    }
  }

  m_undoStack.clear();
  m_redoStack.clear();
  m_rigSourceFrame = QImage();
  m_rigSourceFrameIdx = -1;
  m_frames = loadedFrames;
  m_currentFrame = 0;
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
  return true;
}

bool MobileStudioBridge::openProjectDirectory(const QString &dirUrlOrPath) {
  QString path = dirUrlOrPath.trimmed();
  if (path.startsWith(QStringLiteral("file://")))
    path = QUrl(path).toLocalFile();
  if (path.isEmpty())
    return false;
  QFileInfo info(path);
  if (info.isFile()) {
    if (info.suffix().compare(QStringLiteral("tnz"), Qt::CaseInsensitive) == 0)
      return loadScene(info.absoluteFilePath());
    path = info.absolutePath();
    info = QFileInfo(path);
  }
  if (!info.isDir())
    return false;
  if (info.fileName() == QStringLiteral("scenes"))
    info = QFileInfo(info.absolutePath());
  m_projectsRoot = info.absolutePath();
  selectProject(info.fileName());
  return true;
}


QStringList MobileStudioBridge::projects() const {
  QDir root(m_projectsRoot);
  QStringList list = root.entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
  if (!list.contains(QStringLiteral("sandbox")))
    list.prepend(QStringLiteral("sandbox"));
  return list;
}

QStringList MobileStudioBridge::projectScenes() const {
  QDir dir(m_projectsRoot + QLatin1Char('/') + m_currentProject + QStringLiteral("/scenes"));
  QStringList out;
  for (const QString &f : dir.entryList({QStringLiteral("*.tnz"), QStringLiteral("*.tnz.png")},
                                        QDir::Files, QDir::Time)) {
    QString base = f;
    if (base.endsWith(QStringLiteral(".tnz.png")))
      base.chop(8);
    else if (base.endsWith(QStringLiteral(".tnz")))
      base.chop(4);
    if (!base.isEmpty() && !out.contains(base))
      out.append(base);
  }
  return out;
}

void MobileStudioBridge::selectProject(const QString &name) {
  const QString clean = name.trimmed();
  if (clean.isEmpty())
    return;
  for (const char *sub : {"scenes", "drawings", "extras", "palettes", "outputs"})
    QDir().mkpath(m_projectsRoot + QLatin1Char('/') + clean + QLatin1Char('/') + QLatin1String(sub));
  m_currentProject = clean;
  emit projectsChanged();
}

void MobileStudioBridge::createProject(const QString &name) {
  selectProject(name);
}

bool MobileStudioBridge::createNewScene(const QString &name, int fps) {
  QString clean = name.trimmed();
  if (clean.isEmpty())
    clean = QStringLiteral("untitled1");
  clean.replace(QLatin1Char('/'), QLatin1Char('_'));
  setFps(fps);
  m_frames.clear();
  for (int i = 0; i < 4; ++i)
    m_frames.append(makeBlankFrame());
  m_currentFrame = 0;
  m_undoStack.clear();
  m_redoStack.clear();
  m_scenePath = m_projectsRoot + QLatin1Char('/') + m_currentProject +
                QStringLiteral("/scenes/") + clean + QStringLiteral(".tnz");
  const bool ok = saveScene(m_scenePath);
  emit scenePathChanged();
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
  emit projectsChanged();
  return ok;
}

bool MobileStudioBridge::openProjectScene(const QString &name) {
  const QString path = m_projectsRoot + QLatin1Char('/') + m_currentProject +
                       QStringLiteral("/scenes/") + name + QStringLiteral(".tnz");
  const bool ok = loadScene(path);
  emit projectsChanged();
  return ok;
}

QStringList MobileStudioBridge::browseEntries() const {
  const QString cur = m_browsePath.isEmpty() ? m_projectsRoot : m_browsePath;
  QDir dir(cur);
  QStringList out;
  out.append(QStringLiteral("[..]"));
  for (const QString &d : dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name))
    out.append(QStringLiteral("[DIR] ") + d);
  for (const QString &f : dir.entryList({QStringLiteral("*.tnz")}, QDir::Files, QDir::Time))
    out.append(f);
  return out;
}

void MobileStudioBridge::setBrowsePath(const QString &path) {
  const QString clean = path.trimmed().isEmpty() ? m_projectsRoot : path.trimmed();
  QDir().mkpath(clean);
  m_browsePath = QDir(clean).absolutePath();
  emit browseChanged();
}

bool MobileStudioBridge::activateBrowseEntry(const QString &entry) {
  const QString cur = m_browsePath.isEmpty() ? m_projectsRoot : m_browsePath;
  QDir dir(cur);
  if (entry == QStringLiteral("[..]")) {
    dir.cdUp();
    m_browsePath = dir.absolutePath();
    emit browseChanged();
    return false;
  }
  if (entry.startsWith(QStringLiteral("[DIR] "))) {
    const QString sub = entry.mid(6);
    m_browsePath = dir.filePath(sub);
    emit browseChanged();
    return false;
  }
  return loadScene(dir.filePath(entry));
}


#ifdef Q_OS_ANDROID
#include <QCoreApplication>
#include <QJniEnvironment>
#include <QJniObject>
#include <QtCore/qnativeinterface.h>

static void launchAndroidPicker(bool folderMode) {
  QNativeInterface::QAndroidApplication::runOnAndroidMainThread([folderMode]() {
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid())
      return;
    const char *action = folderMode
        ? "android.intent.action.OPEN_DOCUMENT_TREE"
        : "android.intent.action.OPEN_DOCUMENT";
    QJniObject intent("android/content/Intent", "(Ljava/lang/String;)V",
                      QJniObject::fromString(QLatin1String(action)).object<jstring>());
    if (!folderMode) {
      intent.callObjectMethod(
          "addCategory", "(Ljava/lang/String;)Landroid/content/Intent;",
          QJniObject::fromString(QStringLiteral("android.intent.category.OPENABLE")).object<jstring>());
      intent.callObjectMethod(
          "setType", "(Ljava/lang/String;)Landroid/content/Intent;",
          QJniObject::fromString(QStringLiteral("*/*")).object<jstring>());
    }
    intent.callMethod<QJniObject>(
        "addFlags", "(I)Landroid/content/Intent;",
        jint(0x00000001 | 0x00000040));  // FLAG_GRANT_READ_URI_PERMISSION | FLAG_GRANT_PERSISTABLE_URI_PERMISSION

    QJniObject title = QJniObject::fromString(
        folderMode ? QStringLiteral("Choose Project Folder")
                   : QStringLiteral("Choose Scene (.tnz)"));
    QJniObject chooser = QJniObject::callStaticObjectMethod(
        "android/content/Intent", "createChooser",
        "(Landroid/content/Intent;Ljava/lang/CharSequence;)Landroid/content/Intent;",
        intent.object(), title.object());
    activity.callMethod<void>(
        "startActivityForResult", "(Landroid/content/Intent;I)V",
        chooser.isValid() ? chooser.object() : intent.object(),
        jint(folderMode ? 4101 : 4102));
  });
}
#endif

void MobileStudioBridge::pickSystemFolder() {
#ifdef Q_OS_ANDROID
  launchAndroidPicker(true);
#endif
}

void MobileStudioBridge::pickSystemSceneFile() {
#ifdef Q_OS_ANDROID
  launchAndroidPicker(false);
#endif
}

QImage MobileStudioBridge::frameImageAt(int index) const {
  if (index < 0 || index >= m_frames.size())
    return QImage();
  return m_frames[index];
}

void MobileStudioBridge::setSymmetryEnabled(bool enabled) {
  if (m_symmetryEnabled == enabled)
    return;
  m_symmetryEnabled = enabled;
  emit symmetryEnabledChanged();
  emit canvasReset();
}

void MobileStudioBridge::setPerspectiveGrid(bool enabled) {
  if (m_perspectiveGrid == enabled)
    return;
  m_perspectiveGrid = enabled;
  emit perspectiveGridChanged();
  emit canvasReset();
}

QString MobileStudioBridge::exportFormat(const QString &kind, const QVariantList &holds) {
  const QFileInfo sceneInfo(m_scenePath);
  const QString sceneName = sceneInfo.completeBaseName().isEmpty()
                                ? QStringLiteral("untitled1")
                                : sceneInfo.completeBaseName();
  const QString outDir = currentProjectDir() + QStringLiteral("/outputs");
  QDir().mkpath(outDir);

  QVector<int> exposure;
  exposure.reserve(m_frames.size());
  int totalTicks = 0;
  for (int i = 0; i < m_frames.size(); ++i) {
    const int h = (i < holds.size() && holds[i].toInt() > 0) ? holds[i].toInt() : 1;
    exposure.append(h);
    totalTicks += h;
  }
  const int safeFps = qMax(1, m_fps);
  const int w = qMax(1, m_surfaceSize.width());
  const int h = qMax(1, m_surfaceSize.height());

  if (kind == QStringLiteral("scene")) {
    const QString targetDir = outDir + QLatin1Char('/') + sceneName;
    QDir().mkpath(targetDir);
    const QString tnzFile = targetDir + QLatin1Char('/') + sceneName + QStringLiteral(".tnz");
    saveScene(tnzFile);
    mirrorSavedFileToPreferredFolder(tnzFile, QStringLiteral("outputs"));
  return tnzFile;
  }

  if (kind == QStringLiteral("soundtrack")) {
    const QString wavPath = outDir + QLatin1Char('/') + sceneName + QStringLiteral(".wav");
    const quint32 sampleRate = 22050;
    const quint32 numSamples = static_cast<quint32>(qMax(1, totalTicks) * sampleRate / safeFps);
    const quint32 dataBytes = numSamples * 2;
    QByteArray wav;
    wav.reserve(static_cast<int>(44 + dataBytes));
    auto putU32 = [&](quint32 v) {
      wav.append(char(v & 0xFF));
      wav.append(char((v >> 8) & 0xFF));
      wav.append(char((v >> 16) & 0xFF));
      wav.append(char((v >> 24) & 0xFF));
    };
    auto putU16 = [&](quint16 v) {
      wav.append(char(v & 0xFF));
      wav.append(char((v >> 8) & 0xFF));
    };
    wav.append("RIFF", 4);
    putU32(36 + dataBytes);
    wav.append("WAVEfmt ", 8);
    putU32(16);
    putU16(1);
    putU16(1);
    putU32(sampleRate);
    putU32(sampleRate * 2);
    putU16(2);
    putU16(16);
    wav.append("data", 4);
    putU32(dataBytes);
    wav.append(QByteArray(static_cast<int>(dataBytes), '\0'));
    QFile f(wavPath);
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate))
      f.write(wav);
    return wavPath;
  }

  if (kind == QStringLiteral("xdts")) {
    const QString xdtsPath = outDir + QLatin1Char('/') + sceneName + QStringLiteral(".xdts");
    QJsonArray framesArr;
    int tick = 0;
    for (int i = 0; i < m_frames.size(); ++i) {
      QJsonObject dataObj;
      dataObj.insert(QStringLiteral("id"), 0);
      dataObj.insert(QStringLiteral("values"), QJsonArray{QString::number(i + 1)});
      QJsonObject frameObj;
      frameObj.insert(QStringLiteral("frame"), tick);
      frameObj.insert(QStringLiteral("data"), QJsonArray{dataObj});
      framesArr.append(frameObj);
      tick += exposure[i];
    }
    QJsonObject trackObj;
    trackObj.insert(QStringLiteral("trackNo"), 0);
    trackObj.insert(QStringLiteral("frames"), framesArr);
    QJsonObject fieldObj;
    fieldObj.insert(QStringLiteral("fieldId"), 0);
    fieldObj.insert(QStringLiteral("tracks"), QJsonArray{trackObj});
    QJsonObject headerObj;
    headerObj.insert(QStringLiteral("cut"), sceneName);
    headerObj.insert(QStringLiteral("scene"), QStringLiteral("1"));
    QJsonObject sheetObj;
    sheetObj.insert(QStringLiteral("header"), headerObj);
    sheetObj.insert(QStringLiteral("timeTables"), QJsonArray{fieldObj});
    sheetObj.insert(QStringLiteral("duration"), totalTicks);
    QFile f(xdtsPath);
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
      f.write("exchangeDigitalTimeSheet Save Data\n");
      f.write(QJsonDocument(sheetObj).toJson(QJsonDocument::Indented));
    }
    return xdtsPath;
  }

  if (kind == QStringLiteral("oca")) {
    const QString ocaDir = outDir + QLatin1Char('/') + sceneName + QStringLiteral("_oca");
    QDir().mkpath(ocaDir);
    QJsonArray framesArr;
    int tick = 0;
    for (int i = 0; i < m_frames.size(); ++i) {
      const QString relPng = QStringLiteral("cel_%1.png").arg(i + 1, 4, 10, QLatin1Char('0'));
      m_frames[i].save(ocaDir + QLatin1Char('/') + relPng, "PNG");
      QJsonObject celObj;
      celObj.insert(QStringLiteral("name"), QString::number(i + 1));
      celObj.insert(QStringLiteral("fileName"), relPng);
      celObj.insert(QStringLiteral("frameNumber"), tick);
      celObj.insert(QStringLiteral("duration"), exposure[i]);
      framesArr.append(celObj);
      tick += exposure[i];
    }
    QJsonObject layerObj;
    layerObj.insert(QStringLiteral("name"), QStringLiteral("J"));
    layerObj.insert(QStringLiteral("type"), QStringLiteral("paintlayer"));
    layerObj.insert(QStringLiteral("frames"), framesArr);
    QJsonObject rootObj;
    rootObj.insert(QStringLiteral("ocaVersion"), QStringLiteral("1.1.0"));
    rootObj.insert(QStringLiteral("name"), sceneName);
    rootObj.insert(QStringLiteral("fps"), safeFps);
    rootObj.insert(QStringLiteral("width"), w);
    rootObj.insert(QStringLiteral("height"), h);
    rootObj.insert(QStringLiteral("startTime"), 0);
    rootObj.insert(QStringLiteral("endTime"), totalTicks);
    rootObj.insert(QStringLiteral("layers"), QJsonArray{layerObj});
    const QString ocaPath = ocaDir + QLatin1Char('/') + sceneName + QStringLiteral(".oca");
    QFile f(ocaPath);
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate))
      f.write(QJsonDocument(rootObj).toJson(QJsonDocument::Indented));
    return ocaPath;
  }

  if (kind == QStringLiteral("pdf")) {
    const QString pdfPath = outDir + QLatin1Char('/') + sceneName + QStringLiteral("_xsheet.pdf");
    QPdfWriter writer(pdfPath);
    writer.setTitle(sceneName + QStringLiteral(" Xsheet"));
    writer.setResolution(150);
    QPainter p(&writer);
    int y = 80;
    p.drawText(60, y, QStringLiteral("Tahoma2D Xsheet  |  Scene: %1  |  FPS: %2  |  Total Ticks: %3")
                          .arg(sceneName).arg(safeFps).arg(totalTicks));
    y += 50;
    int tick = 1;
    for (int i = 0; i < m_frames.size(); ++i) {
      const double secs = double(exposure[i]) / double(safeFps);
      p.drawText(60, y, QStringLiteral("Drawing %1   Start Tick: %2   Hold: %3f (%4s)")
                            .arg(i + 1).arg(tick).arg(exposure[i]).arg(secs, 0, 'f', 2));
      tick += exposure[i];
      y += 38;
      if (y > writer.height() - 80) {
        writer.newPage();
        y = 80;
      }
    }
    p.end();
    return pdfPath;
  }

  if (kind == QStringLiteral("sequence")) {
    const QString seqDir = outDir + QLatin1Char('/') + sceneName + QStringLiteral("_seq");
    QDir().mkpath(seqDir);
    int outIdx = 1;
    for (int i = 0; i < m_frames.size(); ++i) {
      for (int rep = 0; rep < exposure[i]; ++rep) {
        const QString file =
            seqDir + QStringLiteral("/%1_%2.png").arg(sceneName).arg(outIdx++, 4, 10, QLatin1Char('0'));
        m_frames[i].save(file, "PNG");
      }
    }
    return seqDir;
  }

  if (kind == QStringLiteral("tvpaint")) {
    const QString tvpPath = outDir + QLatin1Char('/') + sceneName + QStringLiteral("_tvpaint.json");
    QJsonArray imagesArr;
    int tick = 0;
    for (int i = 0; i < m_frames.size(); ++i) {
      QJsonObject imgObj;
      imgObj.insert(QStringLiteral("name"), QString::number(i + 1));
      imgObj.insert(QStringLiteral("position"), tick);
      imgObj.insert(QStringLiteral("length"), exposure[i]);
      imagesArr.append(imgObj);
      tick += exposure[i];
    }
    QJsonObject layerObj;
    layerObj.insert(QStringLiteral("name"), QStringLiteral("J"));
    layerObj.insert(QStringLiteral("instances"), imagesArr);
    QJsonObject clipObj;
    clipObj.insert(QStringLiteral("name"), sceneName);
    clipObj.insert(QStringLiteral("width"), w);
    clipObj.insert(QStringLiteral("height"), h);
    clipObj.insert(QStringLiteral("frame_rate"), safeFps);
    clipObj.insert(QStringLiteral("layers"), QJsonArray{layerObj});
    QFile f(tvpPath);
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate))
      f.write(QJsonDocument(clipObj).toJson(QJsonDocument::Indented));
    return tvpPath;
  }

  if (kind == QStringLiteral("camera")) {
    const QString camPath = outDir + QLatin1Char('/') + sceneName + QStringLiteral("_camera.json");
    QJsonArray keysArr;
    for (int fIdx = 0; fIdx < totalTicks; ++fIdx) {
      QJsonObject key;
      key.insert(QStringLiteral("frame"), fIdx + 1);
      key.insert(QStringLiteral("x"), 0.0);
      key.insert(QStringLiteral("y"), 0.0);
      key.insert(QStringLiteral("z"), 0.0);
      key.insert(QStringLiteral("rotation"), 0.0);
      keysArr.append(key);
    }
    QJsonObject camObj;
    camObj.insert(QStringLiteral("camera"), QStringLiteral("Camera1"));
    camObj.insert(QStringLiteral("fps"), safeFps);
    camObj.insert(QStringLiteral("width"), w);
    camObj.insert(QStringLiteral("height"), h);
    camObj.insert(QStringLiteral("track"), keysArr);
    QFile f(camPath);
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate))
      f.write(QJsonDocument(camObj).toJson(QJsonDocument::Indented));
    return camPath;
  }

  return QString();
}

void MobileStudioBridge::copyCurrentFrame() {
  if (m_currentFrame >= 0 && m_currentFrame < m_frames.size())
    m_clipboardFrame = m_frames[m_currentFrame].copy();
}

void MobileStudioBridge::cutCurrentFrame() {
  if (m_currentFrame < 0 || m_currentFrame >= m_frames.size())
    return;
  pushUndoSnapshot();
  m_clipboardFrame = m_frames[m_currentFrame].copy();
  m_frames[m_currentFrame] = makeBlankFrame();
  emit canvasReset();
}

void MobileStudioBridge::pasteFrame(bool insertNew, bool beforeCurrent) {
  if (m_clipboardFrame.isNull())
    return;
  if (insertNew) {
    const int pos = beforeCurrent ? qMax(0, m_currentFrame)
                                  : qBound(0, m_currentFrame + 1, m_frames.size());
    m_frames.insert(pos, m_clipboardFrame.copy());
    m_currentFrame = pos;
    emit frameCountChanged();
    emit currentFrameChanged();
    emit canvasReset();
    return;
  }
  if (m_currentFrame >= 0 && m_currentFrame < m_frames.size()) {
    pushUndoSnapshot();
    QPainter p(&m_frames[m_currentFrame]);
    p.drawImage(0, 0, m_clipboardFrame);
    p.end();
    emit canvasReset();
  }
}

void MobileStudioBridge::clearCurrentFrame() {
  if (m_currentFrame < 0 || m_currentFrame >= m_frames.size())
    return;
  pushUndoSnapshot();
  m_frames[m_currentFrame] = makeBlankFrame();
  emit canvasReset();
}

void MobileStudioBridge::removeCurrentFrame() {
  if (m_frames.size() <= 1 || m_currentFrame < 0 || m_currentFrame >= m_frames.size()) {
    clearCurrentFrame();
    return;
  }
  m_frames.removeAt(m_currentFrame);
  if (m_currentFrame >= m_frames.size())
    m_currentFrame = m_frames.size() - 1;
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
}

void MobileStudioBridge::insertBlankFrame(bool beforeCurrent) {
  const int pos = beforeCurrent ? qMax(0, m_currentFrame)
                                : qBound(0, m_currentFrame + 1, m_frames.size());
  m_frames.insert(pos, makeBlankFrame());
  m_currentFrame = pos;
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
}

void MobileStudioBridge::setBrushHardness(qreal v) {
  const qreal c = qBound<qreal>(0.0, v, 100.0);
  if (qFuzzyCompare(m_brushHardness, c))
    return;
  m_brushHardness = c;
  emit brushOptionsChanged();
}

void MobileStudioBridge::setBrushSmooth(qreal v) {
  const qreal c = qBound<qreal>(0.0, v, 100.0);
  if (qFuzzyCompare(m_brushSmooth, c))
    return;
  m_brushSmooth = c;
  emit brushOptionsChanged();
}

void MobileStudioBridge::setBrushOpacityMax(qreal v) {
  const qreal c = qBound<qreal>(0.0, v, 100.0);
  if (qFuzzyCompare(m_brushOpacityMax, c))
    return;
  m_brushOpacityMax = c;
  emit brushOptionsChanged();
}

void MobileStudioBridge::setPaintBehind(bool v) {
  if (m_paintBehind == v)
    return;
  m_paintBehind = v;
  emit brushOptionsChanged();
}

void MobileStudioBridge::setLockAlpha(bool v) {
  if (m_lockAlpha == v)
    return;
  m_lockAlpha = v;
  emit brushOptionsChanged();
}

void MobileStudioBridge::requestRuntimePermissions() {
#ifdef Q_OS_ANDROID
  QNativeInterface::QAndroidApplication::runOnAndroidMainThread([]() {
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid())
      return;
    const QStringList wanted = {
        QStringLiteral("android.permission.RECORD_AUDIO"),
        QStringLiteral("android.permission.CAMERA"),
        QStringLiteral("android.permission.READ_MEDIA_AUDIO"),
        QStringLiteral("android.permission.READ_MEDIA_IMAGES"),
        QStringLiteral("android.permission.READ_MEDIA_VIDEO"),
        QStringLiteral("android.permission.READ_EXTERNAL_STORAGE"),
        QStringLiteral("android.permission.WRITE_EXTERNAL_STORAGE"),
    };
    QJniEnvironment env;
    jclass strCls = env->FindClass("java/lang/String");
    jobjectArray arr = env->NewObjectArray(wanted.size(), strCls, nullptr);
    for (int i = 0; i < wanted.size(); ++i) {
      QJniObject s = QJniObject::fromString(wanted[i]);
      env->SetObjectArrayElement(arr, i, s.object<jstring>());
    }
    activity.callMethod<void>("requestPermissions", "([Ljava/lang/String;I)V", arr, jint(4201));
    env->DeleteLocalRef(arr);
  });
#endif
}

void MobileStudioBridge::setActiveFontFamily(const QString &family) {
  if (family.isEmpty() || m_activeFont == family)
    return;
  m_activeFont = family;
  emit loadedFontsChanged();
}

void MobileStudioBridge::pickFontFile() {
#ifdef Q_OS_ANDROID
  QNativeInterface::QAndroidApplication::runOnAndroidMainThread([]() {
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (!activity.isValid())
      return;
    QJniObject intent("android/content/Intent", "(Ljava/lang/String;)V",
                      QJniObject::fromString(QStringLiteral("android.intent.action.OPEN_DOCUMENT")).object<jstring>());
    intent.callObjectMethod("addCategory", "(Ljava/lang/String;)Landroid/content/Intent;",
                            QJniObject::fromString(QStringLiteral("android.intent.category.OPENABLE")).object<jstring>());
    intent.callObjectMethod("setType", "(Ljava/lang/String;)Landroid/content/Intent;",
                            QJniObject::fromString(QStringLiteral("*/*")).object<jstring>());
    activity.callMethod<void>("startActivityForResult", "(Landroid/content/Intent;I)V",
                              intent.object<jobject>(), jint(4205));
  });
#endif
}

void MobileStudioBridge::placeTextAt(qreal x, qreal y, const QString &text,
                                     const QString &fontFamily, int fontSize,
                                     bool bold, bool italic) {
  if (m_frames.isEmpty() || text.trimmed().isEmpty())
    return;
  QImage &frame = m_frames[m_currentFrame];
  const qreal u = (x >= -0.25 && x <= 1.25) ? x : (x / qMax(1, frame.width()));
  const qreal v = (y >= -0.25 && y <= 1.25) ? y : (y / qMax(1, frame.height()));

  m_preTextSnapshot = frame.copy();
  m_textFrameIdx = m_currentFrame;
  m_placedText = text;
  m_placedFont = fontFamily.isEmpty() ? m_activeFont : fontFamily;
  m_placedSize = qBound(8, fontSize, 320);
  m_placedBold = bold;
  m_placedItalic = italic;

  pushUndoSnapshot();
  QPainter tp(&frame);
  tp.setRenderHint(QPainter::Antialiasing, true);
  tp.setRenderHint(QPainter::TextAntialiasing, true);
  tp.scale(qreal(frame.width()) / 1280.0, qreal(frame.height()) / 720.0);
  QColor drawCol = m_brushColor.alpha() == 0 ? QColor(QStringLiteral("#1E1B24")) : m_brushColor;
  drawCol.setAlpha(255);
  tp.setPen(drawCol);
  QFont f(m_placedFont);
  f.setPixelSize(m_placedSize);
  f.setBold(m_placedBold);
  f.setItalic(m_placedItalic);
  tp.setFont(f);
  tp.drawText(QPointF(qBound<qreal>(0.0, u, 1.0) * 1280.0,
                      qBound<qreal>(0.0, v, 1.0) * 720.0),
              m_placedText);
  tp.end();
  emit canvasReset();
}

void MobileStudioBridge::movePlacedText(qreal x, qreal y, int fontSize) {
  if (m_frames.isEmpty() || m_placedText.trimmed().isEmpty() ||
      m_preTextSnapshot.isNull() || m_textFrameIdx != m_currentFrame)
    return;
  QImage &frame = m_frames[m_currentFrame];
  frame = m_preTextSnapshot.copy();
  m_placedSize = qBound(8, fontSize, 320);
  const qreal u = qBound<qreal>(0.0, x, 1.0);
  const qreal v = qBound<qreal>(0.0, y, 1.0);

  QPainter tp(&frame);
  tp.setRenderHint(QPainter::Antialiasing, true);
  tp.setRenderHint(QPainter::TextAntialiasing, true);
  tp.scale(qreal(frame.width()) / 1280.0, qreal(frame.height()) / 720.0);
  QColor drawCol = m_brushColor.alpha() == 0 ? QColor(QStringLiteral("#1E1B24")) : m_brushColor;
  drawCol.setAlpha(255);
  tp.setPen(drawCol);
  QFont f(m_placedFont);
  f.setPixelSize(m_placedSize);
  f.setBold(m_placedBold);
  f.setItalic(m_placedItalic);
  tp.setFont(f);
  tp.drawText(QPointF(u * 1280.0, v * 720.0), m_placedText);
  tp.end();
  emit canvasReset();
}

QString MobileStudioBridge::pollImportedFile() {
#ifdef Q_OS_ANDROID
  QJniObject jPath = QJniObject::getStaticObjectField(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "lastImportedPath", "Ljava/lang/String;");
  if (!jPath.isValid())
    return QString();
  const QString path = jPath.toString().trimmed();
  if (path.isEmpty())
    return QString();
  QJniObject::setStaticField(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "lastImportedPath", "Ljava/lang/String;",
      QJniObject::fromString(QString()).object<jstring>());

  const QFileInfo fi(path);
  const QString ext = fi.suffix().toLower();
  if (ext == QStringLiteral("otf") || ext == QStringLiteral("ttf") ||
      ext == QStringLiteral("ttc")) {
    const QString fontsDir = currentProjectDir() + QStringLiteral("/fonts");
    QDir().mkpath(fontsDir);
    const QString dstFont = fontsDir + QLatin1Char('/') + fi.fileName();
    QFile::remove(dstFont);
    QFile::copy(path, dstFont);
    const int fontId = QFontDatabase::addApplicationFont(dstFont);
    if (fontId >= 0) {
      const QStringList fams = QFontDatabase::applicationFontFamilies(fontId);
      if (!fams.isEmpty()) {
        for (const QString &fam : fams) {
          if (!m_loadedFonts.contains(fam))
            m_loadedFonts.append(fam);
        }
        m_activeFont = fams.first();
        emit loadedFontsChanged();
        return QStringLiteral("Loaded font: ") + fams.first();
      }
    }
    return QStringLiteral("Font file could not be parsed: ") + fi.fileName();
  }
  if (ext == QStringLiteral("tnz")) {
    loadScene(path);
    return QStringLiteral("Loaded scene: ") + fi.fileName();
  }
  if (ext == QStringLiteral("png") || ext == QStringLiteral("jpg") ||
      ext == QStringLiteral("jpeg") || ext == QStringLiteral("webp") ||
      ext == QStringLiteral("bmp")) {
    QImage img(path);
    if (!img.isNull() && !m_frames.isEmpty()) {
      pushUndoSnapshot();
      m_preImageSnapshot = m_frames[m_currentFrame].copy();
      m_placedImage = img;
      m_imageFrameIdx = m_currentFrame;
      m_placedImagePos = QPointF(0.5, 0.5);
      movePlacedImage(0.5, 0.5, 1.0);
      return QStringLiteral("Imported PNG (drag to move): ") + fi.fileName();
    }
  }
  const QString dstDir = currentProjectDir() + QStringLiteral("/inputs");
  QDir().mkpath(dstDir);
  const QString dstPath = dstDir + QLatin1Char('/') + fi.fileName();
  QFile::remove(dstPath);
  QFile::copy(path, dstPath);
  return QStringLiteral("Imported file: ") + fi.fileName();
#else
  return QString();
#endif
}





void MobileStudioBridge::resizeSelectionRegion(qreal nx, qreal ny, qreal nw, qreal nh, qreal newW, qreal newH) {
  if (m_frames.isEmpty() || m_currentFrame < 0 || m_currentFrame < 0 || m_currentFrame >= m_frames.size())
    return;
  QImage &frame = m_frames[m_currentFrame];
  if (frame.isNull())
    return;
  const int fw = frame.width();
  const int fh = frame.height();
  const QRect srcRect = QRect(
      qBound(0, int(qRound(nx * fw)), fw - 1),
      qBound(0, int(qRound(ny * fh)), fh - 1),
      qMax(2, int(qRound(nw * fw))),
      qMax(2, int(qRound(nh * fh))))
      .intersected(QRect(0, 0, fw, fh));
  if (srcRect.width() < 2 || srcRect.height() < 2)
    return;

  pushUndoSnapshot();
  frame.detach();
  const QImage patch = frame.copy(srcRect);
  const int dstW = qBound(4, int(qRound(newW * fw)), fw - srcRect.x());
  const int dstH = qBound(4, int(qRound(newH * fh)), fh - srcRect.y());
  const QImage scaled = patch.scaled(dstW, dstH, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);

  QPainter p(&frame);
  p.setCompositionMode(QPainter::CompositionMode_Source);
  p.fillRect(srcRect, Qt::transparent);
  p.drawImage(srcRect.x(), srcRect.y(), scaled);
  p.end();
  emit canvasReset();
}



void MobileStudioBridge::duplicateFrameRange(int fromFrame1Based, int toFrame1Based, int repeatCount) {
  if (m_frames.isEmpty())
    return;

  const int total = int(m_frames.size());
  const int lo = qBound(1, qMin(fromFrame1Based, toFrame1Based), total) - 1;
  const int hi = qBound(1, qMax(fromFrame1Based, toFrame1Based), total) - 1;
  const int reps = qBound(1, repeatCount, 16);

  QVector<QImage> rebuilt;
  rebuilt.reserve(total + (hi - lo + 1) * reps);
  for (int i = 0; i <= hi; ++i)
    rebuilt.append(m_frames[i]);
  for (int r = 0; r < reps; ++r) {
    for (int i = lo; i <= hi; ++i)
      rebuilt.append(m_frames[i]);
  }
  for (int i = hi + 1; i < total; ++i)
    rebuilt.append(m_frames[i]);

  m_frames.swap(rebuilt);
  m_currentFrame = qBound(0, hi + 1, int(m_frames.size()) - 1);
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
}

void MobileStudioBridge::deleteFrameRange(int fromFrame1Based, int toFrame1Based) {
  if (m_frames.isEmpty())
    return;

  const int total = int(m_frames.size());
  const int lo = qBound(1, qMin(fromFrame1Based, toFrame1Based), total) - 1;
  const int hi = qBound(1, qMax(fromFrame1Based, toFrame1Based), total) - 1;

  if (lo == 0 && hi == total - 1) {
    // Clear the sole remaining frame to pure transparency (alpha = 0), never white
    QImage empty(m_frames[0].size().isEmpty() ? QSize(1280, 720) : m_frames[0].size(),
                 QImage::Format_RGBA8888);
    empty.fill(Qt::transparent);
    m_frames.clear();
    m_frames.append(empty);
    m_currentFrame = 0;
  } else {
    QVector<QImage> remaining;
    remaining.reserve(total - (hi - lo + 1));
    for (int i = 0; i < total; ++i) {
      if (i < lo || i > hi)
        remaining.append(m_frames[i]);
    }
    m_frames.swap(remaining);
    m_currentFrame = qBound(0, lo, int(m_frames.size()) - 1);
  }
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
}

QString MobileStudioBridge::lastSavedScene() {
  QSettings st;
  const QStringList hidden = st.value(QStringLiteral("clearedRecentScenes")).toStringList();
  for (const QString &p : st.value(QStringLiteral("savedScenes")).toStringList()) {
    if (!p.isEmpty() && QFileInfo::exists(p) && !hidden.contains(p))
      return p;
  }
  return QString();
}

QStringList MobileStudioBridge::recentSceneFiles() {
  QSettings st;
  const QStringList hidden = st.value(QStringLiteral("clearedRecentScenes")).toStringList();
  QStringList out;
  for (const QString &p : st.value(QStringLiteral("savedScenes")).toStringList()) {
    if (!p.isEmpty() && QFileInfo::exists(p) && !hidden.contains(p) && !out.contains(p))
      out.append(p);
  }
  for (const QString &p : st.value(QStringLiteral("openedRecentScenes")).toStringList()) {
    if (!p.isEmpty() && QFileInfo::exists(p) && !hidden.contains(p) && !out.contains(p))
      out.append(p);
  }
  const QString appData = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
  const QStringList searchRoots = {
      preferredUserFolder(),
      appData + QStringLiteral("/synced_tree"),
      appData + QStringLiteral("/imported"),
      QFileInfo(currentProjectDir()).absolutePath(),
  };
  for (const QString &rootPath : searchRoots) {
    if (rootPath.isEmpty())
      continue;
    QDir rootDir(rootPath);
    if (!rootDir.exists())
      continue;
    QDirIterator it(rootPath, QStringList{QStringLiteral("*.tnz")},
                    QDir::Files, QDirIterator::Subdirectories);
    while (it.hasNext()) {
      const QString p = it.next();
      if (!hidden.contains(p) && !out.contains(p))
        out.append(p);
    }
  }

  QStringList uniqueOut;
  QSet<QString> seenNames;
  for (const QString &entry : out) {
    const QString key = QFileInfo(entry).fileName().toLower();
    if (key.isEmpty() || seenNames.contains(key))
      continue;
    seenNames.insert(key);
    uniqueOut.append(entry);
  }
  return uniqueOut;
}

void MobileStudioBridge::clearRecentSceneFiles() {
  QStringList hidden = QSettings().value(QStringLiteral("clearedRecentScenes")).toStringList();
  for (const QString &p : recentSceneFiles()) {
    if (!hidden.contains(p))
      hidden.append(p);
  }
  QSettings().setValue(QStringLiteral("clearedRecentScenes"), hidden);
  QSettings().remove(QStringLiteral("recentScenes"));
  QSettings().sync();
}

QStringList MobileStudioBridge::recentProjects() {
  const QStringList hidden = QSettings().value(QStringLiteral("clearedRecentProjects")).toStringList();
  QStringList out;
  const QString base = QFileInfo(currentProjectDir()).absolutePath();
  QDir rootDir(base);
  for (const QFileInfo &d :
       rootDir.entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name)) {
    if (!hidden.contains(d.fileName()))
      out.append(d.fileName());
  }
  return out;
}

void MobileStudioBridge::clearRecentProjects() {
  QStringList hidden = QSettings().value(QStringLiteral("clearedRecentProjects")).toStringList();
  for (const QString &name : recentProjects()) {
    if (!hidden.contains(name))
      hidden.append(name);
  }
  QSettings().setValue(QStringLiteral("clearedRecentProjects"), hidden);
  QSettings().remove(QStringLiteral("recentProjects"));
  QSettings().sync();
}

void MobileStudioBridge::clearCacheFolder() {
  const QString appData = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
  const QStringList dirsToPurge = {
      appData + QStringLiteral("/cache"),
      appData + QStringLiteral("/imported"),
      QStandardPaths::writableLocation(QStandardPaths::CacheLocation),
      currentProjectDir() + QStringLiteral("/cache"),
  };
  for (const QString &path : dirsToPurge) {
    if (path.isEmpty())
      continue;
    QDir d(path);
    if (d.exists())
      d.removeRecursively();
    QDir().mkpath(path);
  }
  m_undoStack.clear();
  m_redoStack.clear();
  m_preImageSnapshot = QImage();
  m_placedImage = QImage();
  m_preTextSnapshot = QImage();
  emit canvasReset();
}

QString MobileStudioBridge::saveSceneVersion() {
  const QFileInfo fi(m_scenePath);
  const QString dir = fi.absolutePath().isEmpty()
                          ? (currentProjectDir() + QStringLiteral("/scenes"))
                          : fi.absolutePath();
  QDir().mkpath(dir);
  const QString stem = fi.completeBaseName().isEmpty()
                           ? QStringLiteral("untitled1")
                           : fi.completeBaseName();
  int ver = 1;
  QString candidate;
  do {
    candidate = QStringLiteral("%1/%2_v%3.tnz").arg(dir, stem).arg(ver++);
  } while (QFileInfo::exists(candidate));
  saveScene(candidate);
  return candidate;
}

QStringList MobileStudioBridge::recentLevelFiles() {
  const QStringList hidden = QSettings().value(QStringLiteral("clearedRecentLevels")).toStringList();
  QStringList out;
  const QStringList filters = {
      QStringLiteral("*.tlv"), QStringLiteral("*.pli"),
      QStringLiteral("*.png"), QStringLiteral("*.jpg"),
      QStringLiteral("*.jpeg"), QStringLiteral("*.webp"),
      QStringLiteral("*.bmp"), QStringLiteral("*.tif"),
  };
  const QString appData = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
  const QStringList searchRoots = {
      preferredUserFolder(),
      appData + QStringLiteral("/synced_tree"),
      appData + QStringLiteral("/imported"),
      currentProjectDir() + QStringLiteral("/levels"),
      currentProjectDir() + QStringLiteral("/inputs"),
  };
  for (const QString &rootPath : searchRoots) {
    if (rootPath.isEmpty())
      continue;
    QDir dir(rootPath);
    if (!dir.exists())
      continue;
    QDirIterator it(rootPath, filters, QDir::Files, QDirIterator::Subdirectories);
    while (it.hasNext()) {
      const QString p = it.next();
      if (!hidden.contains(p) && !out.contains(p))
        out.append(p);
    }
  }
  return out;
}

void MobileStudioBridge::clearRecentLevelFiles() {
  QStringList hidden = QSettings().value(QStringLiteral("clearedRecentLevels")).toStringList();
  for (const QString &p : recentLevelFiles()) {
    if (!hidden.contains(p))
      hidden.append(p);
  }
  QSettings().setValue(QStringLiteral("clearedRecentLevels"), hidden);
  QSettings().remove(QStringLiteral("recentLevels"));
  QSettings().sync();
}

void MobileStudioBridge::setOnionPrevEnabled(bool v) {
  if (m_onionPrev == v)
    return;
  m_onionPrev = v;
  emit onionSkinChanged();
  emit canvasReset();
}

void MobileStudioBridge::setOnionNextEnabled(bool v) {
  if (m_onionNext == v)
    return;
  m_onionNext = v;
  emit onionSkinChanged();
  emit canvasReset();
}

QString MobileStudioBridge::saveSceneNamed(const QString &baseName) {
  QString clean = baseName.trimmed();
  if (clean.endsWith(QStringLiteral(".tnz"), Qt::CaseInsensitive))
    clean.chop(4);
  if (clean.isEmpty())
    clean = QStringLiteral("untitled1");
  clean.replace(QLatin1Char('/'), QLatin1Char('_'));
  const QString dir = currentProjectDir() + QStringLiteral("/scenes");
  QDir().mkpath(dir);
  const QString target = dir + QLatin1Char('/') + clean + QStringLiteral(".tnz");
  saveScene(target);
  return target;
}

void MobileStudioBridge::applyFrameEffect(const QString &effectName) {
  if (m_frames.isEmpty() || m_currentFrame < 0 || m_currentFrame >= m_frames.size())
    return;
  pushUndoSnapshot();
  QImage &img = m_frames[m_currentFrame];
  const int w = img.width();
  const int h = img.height();

  if (effectName == QStringLiteral("Binarize...")) {
    for (int y = 0; y < h; ++y) {
      QRgb *row = reinterpret_cast<QRgb *>(img.scanLine(y));
      for (int x = 0; x < w; ++x) {
        const int a = qAlpha(row[x]);
        if (a == 0)
          continue;
        const int lum = qGray(row[x]);
        row[x] = (lum < 140) ? qRgba(20, 20, 24, 255) : qRgba(0, 0, 0, 0);
      }
    }
  } else if (effectName == QStringLiteral("Color Fade...")) {
    for (int y = 0; y < h; ++y) {
      QRgb *row = reinterpret_cast<QRgb *>(img.scanLine(y));
      for (int x = 0; x < w; ++x) {
        const int a = qAlpha(row[x]);
        if (a > 0)
          row[x] = qRgba(qRed(row[x]), qGreen(row[x]), qBlue(row[x]), qMax(1, int(a * 0.65)));
      }
    }
  } else if (effectName == QStringLiteral("Brightness and Contrast...") ||
             effectName == QStringLiteral("Adjust Levels...")) {
    for (int y = 0; y < h; ++y) {
      QRgb *row = reinterpret_cast<QRgb *>(img.scanLine(y));
      for (int x = 0; x < w; ++x) {
        const int a = qAlpha(row[x]);
        if (a == 0)
          continue;
        const int r = qBound(0, int((qRed(row[x]) - 128) * 1.25 + 136), 255);
        const int g = qBound(0, int((qGreen(row[x]) - 128) * 1.25 + 136), 255);
        const int b = qBound(0, int((qBlue(row[x]) - 128) * 1.25 + 136), 255);
        row[x] = qRgba(r, g, b, a);
      }
    }
  } else if (effectName == QStringLiteral("Adjust Thickness...")) {
    const QImage copy = img.copy();
    QPainter p(&img);
    p.drawImage(1, 0, copy);
    p.drawImage(0, 1, copy);
    p.end();
  } else {
    // Antialias / Remove Vector Overflow / Simplify / Convert: crisp smooth pass
    const QImage smoothed =
        img.scaled(qMax(1, w / 2), qMax(1, h / 2), Qt::IgnoreAspectRatio, Qt::SmoothTransformation)
           .scaled(w, h, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    img = smoothed;
  }
  emit canvasReset();
}

void MobileStudioBridge::reorderFrames(const QString &mode) {
  if (m_frames.size() <= 1)
    return;
  if (mode == QStringLiteral("Reverse")) {
    std::reverse(m_frames.begin(), m_frames.end());
  } else if (mode == QStringLiteral("Swing")) {
    const int orig = m_frames.size();
    for (int i = orig - 2; i > 0; --i)
      m_frames.append(m_frames[i].copy());
    emit frameCountChanged();
  } else if (mode == QStringLiteral("Roll Up")) {
    m_frames.append(m_frames.takeFirst());
  } else if (mode == QStringLiteral("Roll Down")) {
    m_frames.prepend(m_frames.takeLast());
  } else if (mode == QStringLiteral("Random")) {
    for (int i = m_frames.size() - 1; i > 0; --i) {
      const int j = (i * 7 + 3) % (i + 1);
      m_frames.swapItemsAt(i, j);
    }
  }
  emit canvasReset();
}

void MobileStudioBridge::movePlacedImage(qreal normX, qreal normY, qreal scale) {
  if (m_frames.isEmpty() || m_placedImage.isNull() ||
      m_preImageSnapshot.isNull() || m_imageFrameIdx != m_currentFrame)
    return;
  QImage &frame = m_frames[m_currentFrame];
  frame = m_preImageSnapshot.copy();
  const qreal u = qBound<qreal>(0.0, normX, 1.0);
  const qreal v = qBound<qreal>(0.0, normY, 1.0);
  m_placedImagePos = QPointF(u, v);

  const QSize base = m_placedImage.size().scaled(frame.size() * 0.75, Qt::KeepAspectRatio);
  const int dw = qMax(16, qRound(base.width() * qBound<qreal>(0.15, scale, 4.0)));
  const int dh = qMax(16, qRound(base.height() * qBound<qreal>(0.15, scale, 4.0)));
  const int cx = qRound(u * frame.width()) - dw / 2;
  const int cy = qRound(v * frame.height()) - dh / 2;

  QPainter p(&frame);
  p.setRenderHint(QPainter::SmoothPixmapTransform, true);
  p.drawImage(QRect(cx, cy, dw, dh), m_placedImage);
  p.end();
  emit canvasReset();
}

void MobileStudioBridge::resetNewScene() {
  m_undoStack.clear();
  m_redoStack.clear();
  m_preImageSnapshot = QImage();
  m_placedImage = QImage();
  m_preTextSnapshot = QImage();
  m_placedText.clear();
  m_frames.clear();
  QImage blank(1280, 720, QImage::Format_ARGB32_Premultiplied);
  blank.fill(Qt::transparent);
  m_frames.append(blank);
  m_currentFrame = 0;
  const QString scenesDir = currentProjectDir() + QStringLiteral("/scenes");
  QDir().mkpath(scenesDir);
  m_scenePath = scenesDir + QStringLiteral("/untitled1.tnz");
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
}

void MobileStudioBridge::setTargetFrameCount(int count) {
  const int target = qBound(1, count, 500);
  if (m_frames.size() == target)
    return;
  while (m_frames.size() < target) {
    QImage blank(1280, 720, QImage::Format_ARGB32_Premultiplied);
    blank.fill(Qt::transparent);
    m_frames.append(blank);
  }
  while (m_frames.size() > target) {
    m_frames.removeLast();
  }
  if (m_currentFrame >= m_frames.size())
    m_currentFrame = m_frames.size() - 1;
  emit frameCountChanged();
  emit currentFrameChanged();
  emit canvasReset();
}

void MobileStudioBridge::openPermissionSettings() {
#ifdef __ANDROID__
  QJniObject::callStaticMethod<void>(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "openAppPermissionSettings", "()V");
#endif
}

QString MobileStudioBridge::exportMp4(const QVariantList &holds) {
  if (m_frames.isEmpty())
    return QString();
  const QString tmpDir =
      QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + QStringLiteral("/mp4_tmp");
  QDir(tmpDir).removeRecursively();
  QDir().mkpath(tmpDir);

  const QString outDir = currentProjectDir() + QStringLiteral("/outputs");
  QDir().mkpath(outDir);
  const QString stem = QFileInfo(m_scenePath).completeBaseName().isEmpty()
                           ? QStringLiteral("animatic")
                           : QFileInfo(m_scenePath).completeBaseName();
  const QString outMp4 = outDir + QLatin1Char('/') + stem + QStringLiteral(".mp4");

#ifdef __ANDROID__
  QJniEnvironment env;
  jclass strCls = env->FindClass("java/lang/String");
  jobjectArray pathArr = env->NewObjectArray(m_frames.size(), strCls, nullptr);
  jintArray holdArr = env->NewIntArray(m_frames.size());
  QVector<jint> holdVals(m_frames.size(), 1);

  for (int i = 0; i < m_frames.size(); ++i) {
    const QString fp = QStringLiteral("%1/f_%2.png").arg(tmpDir).arg(i, 4, 10, QLatin1Char('0'));
    m_frames[i].save(fp, "PNG");
    QJniObject js = QJniObject::fromString(fp);
    env->SetObjectArrayElement(pathArr, i, js.object<jstring>());
    if (i < holds.size())
      holdVals[i] = qMax(1, holds[i].toInt());
  }
  env->SetIntArrayRegion(holdArr, 0, holdVals.size(), holdVals.constData());

  QJniObject jOut = QJniObject::fromString(outMp4);
  const jboolean ok = QJniObject::callStaticMethod<jboolean>(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "encodePngListToMp4",
      "([Ljava/lang/String;[IILjava/lang/String;)Z",
      pathArr, holdArr, jint(qBound(1, m_fps, 60)), jOut.object<jstring>());
  env->DeleteLocalRef(pathArr);
  env->DeleteLocalRef(holdArr);
  if (!ok)
    return QString();
  if (!m_activeAudioFile.isEmpty() && QFileInfo::exists(m_activeAudioFile)) {
    const QString muxed = outDir + QLatin1Char('/') + stem + QStringLiteral("_audio.mp4");
    QJniObject jV = QJniObject::fromString(outMp4);
    QJniObject jA = QJniObject::fromString(m_activeAudioFile);
    QJniObject jM = QJniObject::fromString(muxed);
    const jboolean muxOk = QJniObject::callStaticMethod<jboolean>(
        "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
        "muxAudioTrimmedGainIntoMp4",
        "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;DDD)Z",
        jV.object<jstring>(), jA.object<jstring>(), jM.object<jstring>(),
        jdouble(m_audioTrimStartSec), jdouble(m_audioTrimEndSec), jdouble(m_audioGain));
    if (muxOk)
      return muxed;
  }
  return outMp4;
#else
  Q_UNUSED(holds);
  return QString();
#endif
}

QString MobileStudioBridge::toggleMicRecording() {
  const QString inDir = currentProjectDir() + QStringLiteral("/inputs");
  QDir().mkpath(inDir);
  const QString recPath = inDir + QStringLiteral("/mic_track.m4a");
#ifdef __ANDROID__
  if (!m_micRecording) {
    QJniObject jPath = QJniObject::fromString(recPath);
    const jboolean started = QJniObject::callStaticMethod<jboolean>(
        "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
        "startMicRecording", "(Ljava/lang/String;)Z", jPath.object<jstring>());
    m_micRecording = (started == JNI_TRUE);
    return m_micRecording ? QStringLiteral("Recording mic -> mic_track.m4a")
                          : QStringLiteral("Mic permission denied or unavailable");
  } else {
    QJniObject jOut = QJniObject::callStaticObjectMethod(
        "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
        "stopMicRecording", "()Ljava/lang/String;");
    m_micRecording = false;
    if (jOut.isValid() && !jOut.toString().isEmpty()) {
      m_activeAudioFile = jOut.toString();
      return QStringLiteral("Saved audio: ") + QFileInfo(m_activeAudioFile).fileName();
    }
    return QStringLiteral("Stopped mic recording");
  }
#else
  m_micRecording = !m_micRecording;
  return m_micRecording ? QStringLiteral("Recording (desktop stub)")
                        : QStringLiteral("Stopped (desktop stub)");
#endif
}

QString MobileStudioBridge::exportGif(const QVariantList &holds) {
  if (m_frames.isEmpty())
    return QString();
  const QString outDir = currentProjectDir() + QStringLiteral("/outputs");
  QDir().mkpath(outDir);
  const QString stem = QFileInfo(m_scenePath).completeBaseName().isEmpty()
                           ? QStringLiteral("animatic")
                           : QFileInfo(m_scenePath).completeBaseName();
  const QString gifPath = outDir + QLatin1Char('/') + stem + QStringLiteral(".gif");

  const int gw = 640;
  const int gh = 360;
  QVector<QImage> rendered;
  rendered.reserve(m_frames.size());
  QHash<quint32, int> hist;
  for (int f = 0; f < m_frames.size(); ++f) {
    QImage scaled(gw, gh, QImage::Format_RGB32);
    scaled.fill(Qt::white);
    QPainter cp(&scaled);
    cp.setRenderHint(QPainter::SmoothPixmapTransform, true);
    cp.drawImage(QRect(0, 0, gw, gh), m_frames[f]);
    cp.end();
    for (int y = 0; y < gh; y += 2) {
      const QRgb *row = reinterpret_cast<const QRgb *>(scaled.constScanLine(y));
      for (int x = 0; x < gw; x += 2) {
        const quint32 qKey = (quint32(qRed(row[x]) & 0xF8) << 16) |
                             (quint32(qGreen(row[x]) & 0xF8) << 8) |
                             quint32(qBlue(row[x]) & 0xF8);
        hist[qKey] += 1;
      }
    }
    rendered.append(scaled);
  }

  // Build adaptive 256-color global palette ranked by frequency
  QVector<QPair<int, quint32>> ranked;
  ranked.reserve(hist.size());
  for (auto it = hist.constBegin(); it != hist.constEnd(); ++it)
    ranked.append(qMakePair(it.value(), it.key()));
  std::sort(ranked.begin(), ranked.end(),
            [](const auto &a, const auto &b) { return a.first > b.first; });

  QVector<QRgb> pal;
  pal.reserve(256);
  pal.append(qRgb(255, 255, 255));
  for (int i = 0; i < ranked.size() && pal.size() < 256; ++i) {
    const quint32 k = ranked[i].second;
    const QRgb c = qRgb((k >> 16) & 0xFF, (k >> 8) & 0xFF, k & 0xFF);
    if (!pal.contains(c))
      pal.append(c);
  }
  while (pal.size() < 256) {
    const int v = (pal.size() * 255) / 256;
    pal.append(qRgb(v, v, v));
  }

  QHash<quint32, quint8> lut;
  auto nearestColor = [&pal, &lut](QRgb px) -> quint8 {
    const quint32 qKey = (quint32(qRed(px) & 0xF8) << 16) |
                         (quint32(qGreen(px) & 0xF8) << 8) |
                         quint32(qBlue(px) & 0xF8);
    auto found = lut.constFind(qKey);
    if (found != lut.constEnd())
      return found.value();
    const int r = qRed(px), g = qGreen(px), b = qBlue(px);
    int bestIdx = 0;
    int bestDist = INT_MAX;
    for (int i = 0; i < 256; ++i) {
      const int dr = r - qRed(pal[i]);
      const int dg = g - qGreen(pal[i]);
      const int db = b - qBlue(pal[i]);
      const int d = dr * dr + dg * dg + db * db;
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
        if (d == 0)
          break;
      }
    }
    lut.insert(qKey, quint8(bestIdx));
    return quint8(bestIdx);
  };

  QByteArray data;
  data.append("GIF89a", 6);
  auto putU16 = [&data](quint16 v) {
    data.append(char(v & 0xff));
    data.append(char((v >> 8) & 0xff));
  };
  putU16(gw);
  putU16(gh);
  data.append(char(0xF7));
  data.append(char(0x00));
  data.append(char(0x00));
  for (int i = 0; i < 256; ++i) {
    data.append(char(qRed(pal[i])));
    data.append(char(qGreen(pal[i])));
    data.append(char(qBlue(pal[i])));
  }
  const char netscapeExt[] = {
      0x21, char(0xFF), 0x0B, 'N', 'E', 'T', 'S', 'C', 'A', 'P', 'E', '2', '.', '0',
      0x03, 0x01, 0x00, 0x00, 0x00
  };
  data.append(netscapeExt, sizeof(netscapeExt));

  const int baseDelayCs = qMax(2, qRound(100.0 / qMax(1, m_fps)));
  for (int f = 0; f < rendered.size(); ++f) {
    const int hold = (f < holds.size()) ? qMax(1, holds[f].toInt()) : 1;
    const quint16 delayCs = quint16(qMin(65535, baseDelayCs * hold));
    data.append(char(0x21));
    data.append(char(0xF9));
    data.append(char(0x04));
    data.append(char(0x04));
    putU16(delayCs);
    data.append(char(0x00));
    data.append(char(0x00));

    data.append(char(0x2C));
    putU16(0);
    putU16(0);
    putU16(gw);
    putU16(gh);
    data.append(char(0x00));
    data.append(char(0x08));

    // Variable-width LZW compression (9..12-bit codes)
    QByteArray lzwBytes;
    quint32 bitBuf = 0;
    int bitCount = 0;
    int codeSize = 9;
    int nextCode = 258;
    const int clearCode = 256;
    const int eoiCode = 257;
    QHash<quint32, int> dict;
    dict.reserve(4096);

    auto emitCode = [&](int code) {
      bitBuf |= (quint32(code) << bitCount);
      bitCount += codeSize;
      while (bitCount >= 8) {
        lzwBytes.append(char(bitBuf & 0xFF));
        bitBuf >>= 8;
        bitCount -= 8;
      }
    };

    emitCode(clearCode);
    int prefix = -1;
    for (int y = 0; y < gh; ++y) {
      const QRgb *row = reinterpret_cast<const QRgb *>(rendered[f].constScanLine(y));
      for (int x = 0; x < gw; ++x) {
        const quint8 k = nearestColor(row[x]);
        if (prefix < 0) {
          prefix = k;
          continue;
        }
        const quint32 pairKey = (quint32(prefix) << 8) | k;
        auto it = dict.constFind(pairKey);
        if (it != dict.constEnd()) {
          prefix = it.value();
        } else {
          emitCode(prefix);
          if (nextCode < 4096) {
            dict.insert(pairKey, nextCode++);
            if (nextCode == (1 << codeSize) && codeSize < 12)
              codeSize += 1;
          } else {
            emitCode(clearCode);
            dict.clear();
            codeSize = 9;
            nextCode = 258;
          }
          prefix = k;
        }
      }
    }
    if (prefix >= 0)
      emitCode(prefix);
    emitCode(eoiCode);
    if (bitCount > 0)
      lzwBytes.append(char(bitBuf & 0xFF));

    for (int pos = 0; pos < lzwBytes.size(); pos += 255) {
      const int chunk = qMin(255, lzwBytes.size() - pos);
      data.append(char(chunk));
      data.append(lzwBytes.constData() + pos, chunk);
    }
    data.append(char(0x00));
  }
  data.append(char(0x3B));

  QFile out(gifPath);
  if (!out.open(QIODevice::WriteOnly))
    return QString();
  out.write(data);
  out.close();
  mirrorSavedFileToPreferredFolder(gifPath, QStringLiteral("outputs"));
  return gifPath;
}

static QPolygonF rdpSimplify(const QPolygonF &pts, qreal eps) {
  if (pts.size() <= 2)
    return pts;
  qreal maxDist = 0.0;
  int split = 0;
  const QPointF a = pts.first();
  const QPointF b = pts.last();
  const qreal dx = b.x() - a.x();
  const qreal dy = b.y() - a.y();
  const qreal len = qHypot(dx, dy);
  for (int i = 1; i < pts.size() - 1; ++i) {
    const qreal d = (len < 1e-6)
        ? QLineF(pts[i], a).length()
        : qAbs(dy * pts[i].x() - dx * pts[i].y() + b.x() * a.y() - b.y() * a.x()) / len;
    if (d > maxDist) {
      maxDist = d;
      split = i;
    }
  }
  if (maxDist > eps) {
    QPolygonF left = rdpSimplify(pts.mid(0, split + 1), eps);
    const QPolygonF right = rdpSimplify(pts.mid(split), eps);
    left.pop_back();
    return left + right;
  }
  QPolygonF endPts;
  endPts << a << b;
  return endPts;
}

void MobileStudioBridge::processVectorLevel(const QString &op) {
  if (m_frames.isEmpty())
    return;
  QImage &frame = m_frames[m_currentFrame];
  pushUndoSnapshot();
  if (op == QStringLiteral("Convert to Vectors...")) {
    QVector<QPolygonF> extracted;
    const int step = 6;
    for (int y = 0; y < frame.height(); y += step) {
      QPolygonF run;
      const QRgb *row = reinterpret_cast<const QRgb *>(frame.constScanLine(y));
      for (int x = 0; x < frame.width(); x += step) {
        if (qAlpha(row[x]) > 96) {
          run << QPointF(x, y);
        } else if (run.size() >= 2) {
          extracted.append(run);
          run.clear();
        } else {
          run.clear();
        }
      }
      if (run.size() >= 2)
        extracted.append(run);
    }
    m_vectorStrokes = extracted;
  } else if (op == QStringLiteral("Replace Vectors with Simplified Vectors")) {
    for (QPolygonF &poly : m_vectorStrokes)
      poly = rdpSimplify(poly, 4.0);
  } else if (op == QStringLiteral("Remove Vector Overflow")) {
    const QRectF bounds(0, 0, frame.width(), frame.height());
    for (QPolygonF &poly : m_vectorStrokes) {
      for (QPointF &pt : poly) {
        pt.setX(qBound(bounds.left(), pt.x(), bounds.right()));
        pt.setY(qBound(bounds.top(), pt.y(), bounds.bottom()));
      }
    }
  }
  if (!m_vectorStrokes.isEmpty()) {
    frame.fill(Qt::transparent);
    QPainter p(&frame);
    p.setRenderHint(QPainter::Antialiasing, true);
    p.setPen(QPen(m_brushColor.alpha() ? m_brushColor : QColor(QStringLiteral("#1E1B24")),
                  qMax<qreal>(2.0, m_brushSize), Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    for (const QPolygonF &poly : m_vectorStrokes)
      p.drawPolyline(poly);
    p.end();
  }
  emit canvasReset();
}

void MobileStudioBridge::addColumnLayer(const QString &name) {
  if (m_frames.isEmpty())
    return;
  m_columnNames.append(name.trimmed().isEmpty()
                           ? QStringLiteral("Col%1").arg(m_columnNames.size() + 1)
                           : name.trimmed());
  m_columnLayers.append(m_frames[m_currentFrame].copy());
  emit canvasReset();
}

QVariantList MobileStudioBridge::columnVisibleList() const {
  QVariantList out;
  for (int i = 0; i < m_columnNames.size(); ++i)
    out.append(i < m_columnVisible.size() ? m_columnVisible[i] : true);
  return out;
}

QVariantList MobileStudioBridge::columnOpacityList() const {
  QVariantList out;
  for (int i = 0; i < m_columnNames.size(); ++i)
    out.append(i < m_columnOpacity.size() ? m_columnOpacity[i] : 1.0);
  return out;
}

void MobileStudioBridge::compositeColumnsAndFx(const QString &fxName) {
  if (m_frames.isEmpty())
    return;
  pushUndoSnapshot();
  QImage &frame = m_frames[m_currentFrame];
  QPainter p(&frame);
  for (int i = 0; i < m_columnLayers.size(); ++i) {
    const bool vis = (i < m_columnVisible.size()) ? m_columnVisible[i] : true;
    const qreal alpha = (i < m_columnOpacity.size()) ? qBound<qreal>(0.0, m_columnOpacity[i], 1.0) : 1.0;
    if (!vis || alpha <= 0.0 || m_columnLayers[i].isNull())
      continue;
    const QString bm = (i < m_columnBlendModes.size()) ? m_columnBlendModes[i] : QStringLiteral("Normal");
    if (bm == QStringLiteral("Multiply")) p.setCompositionMode(QPainter::CompositionMode_Multiply);
    else if (bm == QStringLiteral("Screen")) p.setCompositionMode(QPainter::CompositionMode_Screen);
    else if (bm == QStringLiteral("Add")) p.setCompositionMode(QPainter::CompositionMode_Plus);
    else p.setCompositionMode(QPainter::CompositionMode_SourceOver);
    p.setOpacity(alpha);
    p.drawImage(frame.rect(), m_columnLayers[i]);
  }
  p.end();
  if (!fxName.isEmpty())
    applyFrameEffect(fxName);
  emit canvasReset();
}

QString MobileStudioBridge::renderBatchRange(int startFrame, int endFrame, const QString &format) {
  if (m_frames.isEmpty())
    return QString();
  const int lo = qBound(0, startFrame, m_frames.size() - 1);
  const int hi = qBound(lo, endFrame, m_frames.size() - 1);
  const QVector<QImage> savedFrames = m_frames;
  QVector<QImage> slice;
  for (int i = lo; i <= hi; ++i)
    slice.append(savedFrames[i]);
  m_frames = slice;
  QVariantList holds;
  for (int i = 0; i < slice.size(); ++i)
    holds.append(1);
  QString out;
  if (format.compare(QStringLiteral("gif"), Qt::CaseInsensitive) == 0)
    out = exportGif(holds);
  else if (format.compare(QStringLiteral("mp4"), Qt::CaseInsensitive) == 0)
    out = exportMp4(holds);
  else
    out = exportFormat(QStringLiteral("sequence"), holds);
  m_frames = savedFrames;
  emit canvasReset();
  return out;
}

QString MobileStudioBridge::runToonzScript(const QString &scriptPathOrCode) {
  QString code = scriptPathOrCode.trimmed();
  if (QFileInfo::exists(code)) {
    QFile f(code);
    if (f.open(QIODevice::ReadOnly | QIODevice::Text))
      code = QString::fromUtf8(f.readAll());
  }
  if (code.isEmpty())
    return QStringLiteral("Empty script");
  QJSEngine engine;
  QJSValue sceneObj = engine.newQObject(this);
  engine.globalObject().setProperty(QStringLiteral("scene"), sceneObj);
  engine.globalObject().setProperty(QStringLiteral("Scene"), sceneObj);
  engine.evaluate(QStringLiteral(
      "function Transform(tx, ty, rot, sx, sy) {"
      "  this.tx = tx || 0; this.ty = ty || 0; this.rot = rot || 0;"
      "  this.sx = (sx === undefined) ? 1 : sx; this.sy = (sy === undefined) ? 1 : sy;"
      "  this.translate = function(x, y) { this.tx += x; this.ty += y; return this; };"
      "  this.rotate = function(deg) { this.rot += deg; return this; };"
      "  this.scale = function(x, y) { this.sx *= x; this.sy *= (y === undefined ? x : y); return this; };"
      "}"
      "function ImageBuilder(w, h) {"
      "  this.width = w || 1280; this.height = h || 720;"
      "  this.add = function(img, tr) { if (tr && tr.rot) scene.applyBoneRotate(0.5, 0.5, tr.rot); return this; };"
      "  this.build = function() { scene.compositeColumnsAndFx('Antialias...'); return this; };"
      "}"
      "function Column(name) {"
      "  this.name = name || 'Col1';"
      "  this.setVisible = function(i, v) { scene.setColumnVisible(i, v); return this; };"
      "  this.setOpacity = function(i, a) { scene.setColumnOpacity(i, a); return this; };"
      "}"
      "function FxNode(fxName) {"
      "  this.fx = fxName || 'Antialias...';"
      "  this.connectTo = function(target) { scene.connectFxNode('Col1', target || 'Output', this.fx); return this; };"
      "}"
      "function BatchQueue() {"
      "  this.render = function(s, e, fmt) { return scene.renderBatchRange(s || 0, e || 0, fmt || 'mp4'); };"
      "}"
      "function Level(name) {"
      "  this.name = name || 'A';"
      "  this.load = function(p) { return scene.loadScene(p); };"
      "  this.save = function() { return scene.saveScene(); };"
      "}"
  ));
  const QJSValue res = engine.evaluate(code);
  if (res.isError())
    return QStringLiteral("Script error line %1: %2")
        .arg(res.property(QStringLiteral("lineNumber")).toInt())
        .arg(res.toString());
  emit canvasReset();
  return QStringLiteral("Script OK: ") + res.toString();
}

void MobileStudioBridge::moveBezierHandle(int curveIdx, int handleIdx, qreal normX, qreal normY) {
  if (m_frames.isEmpty())
    return;
  if (m_bezierCurves.isEmpty()) {
    for (const QPolygonF &poly : m_vectorStrokes) {
      if (poly.size() >= 2) {
        const QPointF p0 = poly.first();
        const QPointF p1 = poly.last();
        const QPointF c1 = p0 + (p1 - p0) * 0.33 + QPointF(0, -28);
        const QPointF c2 = p0 + (p1 - p0) * 0.66 + QPointF(0, 28);
        m_bezierCurves.append({p0, c1, c2, p1, qMax<qreal>(2.0, m_brushSize)});
      }
    }
  }
  if (m_bezierCurves.isEmpty())
    return;
  QImage &frame = m_frames[m_currentFrame];
  const int ci = qBound(0, curveIdx, m_bezierCurves.size() - 1);
  const QPointF pt(qBound<qreal>(0.0, normX, 1.0) * frame.width(),
                   qBound<qreal>(0.0, normY, 1.0) * frame.height());
  if (handleIdx == 0) m_bezierCurves[ci].p0 = pt;
  else if (handleIdx == 1) m_bezierCurves[ci].c1 = pt;
  else if (handleIdx == 2) m_bezierCurves[ci].c2 = pt;
  else m_bezierCurves[ci].p1 = pt;

  pushUndoSnapshot();
  frame.fill(Qt::transparent);
  QPainter p(&frame);
  p.setRenderHint(QPainter::Antialiasing, true);
  for (const CubicSeg &seg : m_bezierCurves) {
    QPainterPath path(seg.p0);
    path.cubicTo(seg.c1, seg.c2, seg.p1);
    p.setPen(QPen(m_brushColor.alpha() ? m_brushColor : QColor(QStringLiteral("#1E1B24")),
                  seg.width, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p.drawPath(path);
  }
  p.end();
  emit canvasReset();
}

void MobileStudioBridge::applyBoneRotate(qreal pivotX, qreal pivotY, qreal angleDeg) {
  if (m_frames.isEmpty())
    return;
  if (m_rigSourceFrame.isNull() || m_rigSourceFrameIdx != m_currentFrame) {
    m_rigSourceFrame = m_frames[m_currentFrame].copy();
    m_rigSourceFrameIdx = m_currentFrame;
    pushUndoSnapshot();
  }
  QImage &frame = m_frames[m_currentFrame];
  const QPointF piv(qBound<qreal>(0.0, pivotX, 1.0) * frame.width(),
                    qBound<qreal>(0.0, pivotY, 1.0) * frame.height());
  frame.fill(Qt::transparent);
  QPainter p(&frame);
  p.setRenderHint(QPainter::SmoothPixmapTransform, true);
  p.translate(piv);
  p.rotate(angleDeg);
  p.translate(-piv);
  p.drawImage(0, 0, m_rigSourceFrame);
  p.end();
  emit canvasReset();
}

void MobileStudioBridge::applyPlasticWarp(qreal dragX, qreal dragY, qreal radiusNorm) {
  if (m_frames.isEmpty())
    return;
  if (m_rigSourceFrame.isNull() || m_rigSourceFrameIdx != m_currentFrame) {
    m_rigSourceFrame = m_frames[m_currentFrame].copy();
    m_rigSourceFrameIdx = m_currentFrame;
    pushUndoSnapshot();
  }
  QImage &frame = m_frames[m_currentFrame];
  frame.fill(Qt::transparent);
  const int w = frame.width();
  const int h = frame.height();
  const qreal rad = qMax<qreal>(40.0, radiusNorm * w);
  const QPointF center(w * 0.5, h * 0.5);
  for (int y = 0; y < h; ++y) {
    QRgb *dstRow = reinterpret_cast<QRgb *>(frame.scanLine(y));
    for (int x = 0; x < w; ++x) {
      const qreal dx = x - center.x();
      const qreal dy = y - center.y();
      const qreal dist = qHypot(dx, dy);
      const qreal weight = (dist < rad) ? (1.0 - dist / rad) : 0.0;
      const int sx = qBound(0, qRound(x - dragX * weight * 48.0), w - 1);
      const int sy = qBound(0, qRound(y - dragY * weight * 48.0), h - 1);
      dstRow[x] = m_rigSourceFrame.pixel(sx, sy);
    }
  }
  emit canvasReset();
}

void MobileStudioBridge::setColumnVisible(int idx, bool visible) {
  while (m_columnVisible.size() < m_columnNames.size())
    m_columnVisible.append(true);
  if (idx >= 0 && idx < m_columnVisible.size()) {
    m_columnVisible[idx] = visible;
    emit columnsChanged();
    compositeColumnsAndFx(QString());
  }
}

void MobileStudioBridge::setColumnOpacity(int idx, qreal opacity) {
  while (m_columnOpacity.size() < m_columnNames.size())
    m_columnOpacity.append(1.0);
  if (idx >= 0 && idx < m_columnOpacity.size()) {
    m_columnOpacity[idx] = qBound<qreal>(0.0, opacity, 1.0);
    emit columnsChanged();
    compositeColumnsAndFx(QString());
  }
}

void MobileStudioBridge::connectFxNode(const QString &fromNode, const QString &toNode, const QString &fxName) {
  m_activeFxLink = fromNode + QStringLiteral(" -> ") + toNode +
                   (fxName.isEmpty() ? QString() : (QStringLiteral(" [") + fxName + QLatin1Char(']')));
  compositeColumnsAndFx(fxName);
  emit columnsChanged();
}

void MobileStudioBridge::setAudioEdit(qreal trimStartSec, qreal trimEndSec, qreal gain) {
  m_audioTrimStartSec = qMax<qreal>(0.0, trimStartSec);
  m_audioTrimEndSec = qMax<qreal>(0.0, trimEndSec);
  m_audioGain = qBound<qreal>(0.0, gain, 3.0);
}

QStringList MobileStudioBridge::analyzeAudioLipSync() {
  m_lipSyncCues.clear();
#ifdef __ANDROID__
  QJniObject jPath = QJniObject::fromString(m_activeAudioFile);
  QJniObject jRes = QJniObject::callStaticObjectMethod(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "decodeAudioLipSyncCues",
      "(Ljava/lang/String;ID)Ljava/lang/String;",
      jPath.object<jstring>(), jint(qMax(1, m_frames.size())), jdouble(m_audioGain));
  if (jRes.isValid()) {
    const QString packed = jRes.toString().trimmed();
    if (!packed.isEmpty())
      m_lipSyncCues = packed.split(QLatin1Char('|'), Qt::SkipEmptyParts);
  }
#endif
  emit lipSyncChanged();
  return m_lipSyncCues;
}

void MobileStudioBridge::setColumnBlendMode(int idx, const QString &mode) {
  while (m_columnBlendModes.size() < m_columnNames.size())
    m_columnBlendModes.append(QStringLiteral("Normal"));
  if (idx >= 0 && idx < m_columnBlendModes.size()) {
    m_columnBlendModes[idx] = mode;
    emit columnsChanged();
    compositeColumnsAndFx(QString());
  }
}

void MobileStudioBridge::moveColumnOrder(int fromIdx, int toIdx) {
  if (fromIdx < 0 || toIdx < 0 || fromIdx >= m_columnLayers.size() ||
      toIdx >= m_columnLayers.size() || fromIdx == toIdx)
    return;
  m_columnLayers.swapItemsAt(fromIdx, toIdx);
  if (fromIdx < m_columnNames.size() && toIdx < m_columnNames.size())
    m_columnNames.swapItemsAt(fromIdx, toIdx);
  emit columnsChanged();
  compositeColumnsAndFx(QString());
}

void MobileStudioBridge::resetRigSource() {
  m_rigSourceFrame = QImage();
  m_rigSourceFrameIdx = -1;
}

void MobileStudioBridge::setRigKeyframe(int frameIdx, qreal angleDeg, qreal warpX, qreal warpY) {
  for (RigKey &rk : m_rigKeys) {
    if (rk.frame == frameIdx) {
      rk.angle = angleDeg;
      rk.wx = warpX;
      rk.wy = warpY;
      return;
    }
  }
  m_rigKeys.append({frameIdx, angleDeg, warpX, warpY});
  std::sort(m_rigKeys.begin(), m_rigKeys.end(),
            [](const RigKey &a, const RigKey &b) { return a.frame < b.frame; });
}

void MobileStudioBridge::applyRigTimelineInterpolation() {
  if (m_rigKeys.size() < 2 || m_frames.isEmpty())
    return;
  const int saved = m_currentFrame;
  for (int i = 0; i + 1 < m_rigKeys.size(); ++i) {
    const RigKey &a = m_rigKeys[i];
    const RigKey &b = m_rigKeys[i + 1];
    const int span = qMax(1, b.frame - a.frame);
    for (int f = a.frame; f <= b.frame && f < m_frames.size(); ++f) {
      const qreal t = qreal(f - a.frame) / span;
      m_currentFrame = f;
      resetRigSource();
      applyBoneRotate(0.5, 0.5, a.angle + (b.angle - a.angle) * t);
    }
  }
  m_currentFrame = saved;
  emit canvasReset();
}

QVariantList MobileStudioBridge::audioWaveformPeaks(int buckets) {
  QVariantList out;
#ifdef __ANDROID__
  QJniObject jPath = QJniObject::fromString(m_activeAudioFile);
  QJniObject jPeaks = QJniObject::callStaticObjectMethod(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "extractWaveformPeaks", "(Ljava/lang/String;I)Ljava/lang/String;",
      jPath.object<jstring>(), jint(qBound(8, buckets, 128)));
  if (jPeaks.isValid()) {
    for (const QString &tok : jPeaks.toString().split(QLatin1Char(','), Qt::SkipEmptyParts))
      out.append(tok.toDouble());
  }
#else
  Q_UNUSED(buckets);
#endif
  return out;
}

QString MobileStudioBridge::saveVectorSidecar() {
  const QString dir = currentProjectDir() + QStringLiteral("/levels");
  QDir().mkpath(dir);
  const QString path = dir + QStringLiteral("/vectors.pli.json");
  QJsonArray arr;
  for (const CubicSeg &seg : m_bezierCurves) {
    QJsonObject o;
    o[QStringLiteral("p0x")] = seg.p0.x();
    o[QStringLiteral("p0y")] = seg.p0.y();
    o[QStringLiteral("c1x")] = seg.c1.x();
    o[QStringLiteral("c1y")] = seg.c1.y();
    o[QStringLiteral("c2x")] = seg.c2.x();
    o[QStringLiteral("c2y")] = seg.c2.y();
    o[QStringLiteral("p1x")] = seg.p1.x();
    o[QStringLiteral("p1y")] = seg.p1.y();
    o[QStringLiteral("w")] = seg.width;
    arr.append(o);
  }
  QFile f(path);
  if (f.open(QIODevice::WriteOnly)) {
    f.write(QJsonDocument(arr).toJson(QJsonDocument::Compact));
    f.close();
  }
  mirrorSavedFileToPreferredFolder(path, QStringLiteral("levels"));
  return path;
}

void MobileStudioBridge::applyCustomShaderKernel(const QString &jsBody) {
  if (m_frames.isEmpty() || jsBody.trimmed().isEmpty())
    return;
  QJSEngine eng;
  QJSValue fn = eng.evaluate(
      QStringLiteral("(function(r,g,b,a){ ") + jsBody + QStringLiteral(" })"));
  if (!fn.isCallable())
    return;
  QImage &img = m_frames[m_currentFrame];
  const int w = img.width();
  const int h = img.height();
  int minX = w, minY = h, maxX = -1, maxY = -1;
  for (int y = 0; y < h; ++y) {
    const QRgb *row = reinterpret_cast<const QRgb *>(img.constScanLine(y));
    for (int x = 0; x < w; ++x) {
      if (qAlpha(row[x]) != 0) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < minX || maxY < minY)
    return;
  pushUndoSnapshot();
  QJSValueList args{0, 0, 0, 0};
  for (int y = minY; y <= maxY; ++y) {
    QRgb *row = reinterpret_cast<QRgb *>(img.scanLine(y));
    for (int x = minX; x <= maxX; ++x) {
      const QRgb px = row[x];
      const int a = qAlpha(px);
      if (a == 0)
        continue;
      args[0] = qRed(px);
      args[1] = qGreen(px);
      args[2] = qBlue(px);
      args[3] = a;
      const QJSValue out = fn.call(args);
      if (out.isArray() && out.property(QStringLiteral("length")).toInt() >= 4) {
        row[x] = qRgba(
            qBound(0, out.property(0).toInt(), 255),
            qBound(0, out.property(1).toInt(), 255),
            qBound(0, out.property(2).toInt(), 255),
            qBound(0, out.property(3).toInt(), 255));
      }
    }
  }
  emit canvasReset();
}

void MobileStudioBridge::captureCameraFrame() {
#ifdef __ANDROID__
  QJniObject jPath = QJniObject::fromString(
      currentProjectDir() + QStringLiteral("/inputs/camera_frame.png"));
  QJniObject::callStaticMethod<void>(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "launchCameraCapture", "(Ljava/lang/String;)V", jPath.object<jstring>());
#endif
}

QStringList MobileStudioBridge::columnBlendModeList() const {
  QStringList out;
  for (int i = 0; i < m_columnNames.size(); ++i)
    out.append(i < m_columnBlendModes.size() ? m_columnBlendModes[i] : QStringLiteral("Normal"));
  return out;
}

bool MobileStudioBridge::loadVectorSidecar() {
  if (m_frames.isEmpty())
    return false;
  const QString path = currentProjectDir() + QStringLiteral("/levels/vectors.pli.json");
  QFile f(path);
  if (!f.open(QIODevice::ReadOnly))
    return false;
  const QJsonDocument doc = QJsonDocument::fromJson(f.readAll());
  f.close();
  if (!doc.isArray())
    return false;
  m_bezierCurves.clear();
  for (const QJsonValue &v : doc.array()) {
    const QJsonObject o = v.toObject();
    m_bezierCurves.append({
        QPointF(o[QStringLiteral("p0x")].toDouble(), o[QStringLiteral("p0y")].toDouble()),
        QPointF(o[QStringLiteral("c1x")].toDouble(), o[QStringLiteral("c1y")].toDouble()),
        QPointF(o[QStringLiteral("c2x")].toDouble(), o[QStringLiteral("c2y")].toDouble()),
        QPointF(o[QStringLiteral("p1x")].toDouble(), o[QStringLiteral("p1y")].toDouble()),
        qMax<qreal>(1.0, o[QStringLiteral("w")].toDouble(3.0)),
    });
  }
  pushUndoSnapshot();
  QImage &frame = m_frames[m_currentFrame];
  frame.fill(Qt::transparent);
  QPainter p(&frame);
  p.setRenderHint(QPainter::Antialiasing, true);
  for (const CubicSeg &seg : m_bezierCurves) {
    QPainterPath pathObj(seg.p0);
    pathObj.cubicTo(seg.c1, seg.c2, seg.p1);
    p.setPen(QPen(m_brushColor.alpha() ? m_brushColor : QColor(QStringLiteral("#1E1B24")),
                  seg.width, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p.drawPath(pathObj);
  }
  p.end();
  emit canvasReset();
  return !m_bezierCurves.isEmpty();
}

void MobileStudioBridge::solveTwoBoneIk(qreal targetX, qreal targetY, qreal upperLen, qreal lowerLen) {
  const qreal dx = targetX - 0.5;
  const qreal dy = targetY - 0.5;
  const qreal l1 = qMax<qreal>(0.05, upperLen);
  const qreal l2 = qMax<qreal>(0.05, lowerLen);
  const qreal d = qBound(qAbs(l1 - l2) + 1e-4, qHypot(dx, dy), l1 + l2 - 1e-4);
  const qreal baseAngle = qAtan2(dy, dx);
  const qreal cosAlpha = qBound<qreal>(-1.0, (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), 1.0);
  const qreal totalDeg = qRadiansToDegrees(baseAngle + qAcos(cosAlpha));
  applyBoneRotate(0.5, 0.5, totalDeg);
}

QString MobileStudioBridge::mixAudioTracks(const QStringList &paths) {
  const QString inDir = currentProjectDir() + QStringLiteral("/inputs");
  QDir().mkpath(inDir);
  const QString outM4a = inDir + QStringLiteral("/mixed_track.m4a");
#ifdef __ANDROID__
  QJniEnvironment env;
  jclass strCls = env->FindClass("java/lang/String");
  jobjectArray arr = env->NewObjectArray(paths.size(), strCls, nullptr);
  for (int i = 0; i < paths.size(); ++i) {
    QJniObject js = QJniObject::fromString(paths[i]);
    env->SetObjectArrayElement(arr, i, js.object<jstring>());
  }
  QJniObject jOut = QJniObject::fromString(outM4a);
  const jboolean ok = QJniObject::callStaticMethod<jboolean>(
      "io/github/nickstupendous/tahoma2dmobile/TahomaMobileActivity",
      "mixAudioTracksToM4a", "([Ljava/lang/String;Ljava/lang/String;)Z",
      arr, jOut.object<jstring>());
  env->DeleteLocalRef(arr);
  if (ok) {
    m_activeAudioFile = outM4a;
    return outM4a;
  }
#else
  Q_UNUSED(paths);
#endif
  return QString();
}

QString MobileStudioBridge::mixProjectAudioClips() {
  const QString appData = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
  const QStringList roots = {
      currentProjectDir() + QStringLiteral("/inputs"),
      appData + QStringLiteral("/imported"),
      appData + QStringLiteral("/synced_tree"),
  };
  const QStringList filters = {
      QStringLiteral("*.m4a"), QStringLiteral("*.aac"), QStringLiteral("*.wav"),
  };
  QStringList clips;
  for (const QString &r : roots) {
    if (!QDir(r).exists())
      continue;
    QDirIterator it(r, filters, QDir::Files, QDirIterator::Subdirectories);
    while (it.hasNext()) {
      const QString p = it.next();
      if (!p.endsWith(QStringLiteral("mixed_track.m4a")) && !clips.contains(p))
        clips.append(p);
    }
  }
  if (clips.isEmpty())
    return QString();
  if (clips.size() == 1) {
    m_activeAudioFile = clips.first();
    return clips.first();
  }
  return mixAudioTracks(clips);
}

void MobileStudioBridge::applyBoneChain(const QVariantList &anglesDeg) {
  if (m_frames.isEmpty() || anglesDeg.isEmpty())
    return;
  if (m_rigSourceFrame.isNull() || m_rigSourceFrameIdx != m_currentFrame) {
    m_rigSourceFrame = m_frames[m_currentFrame].copy();
    m_rigSourceFrameIdx = m_currentFrame;
    pushUndoSnapshot();
  }
  QImage &frame = m_frames[m_currentFrame];
  const int w = frame.width();
  const int h = frame.height();
  const int nBones = anglesDeg.size();
  const qreal segLen = (h * 0.45) / qMax(1, nBones);
  frame.fill(Qt::transparent);
  QPainter p(&frame);
  p.setRenderHint(QPainter::SmoothPixmapTransform, true);
  p.translate(w * 0.5, h * 0.72);
  for (int i = 0; i < nBones; ++i) {
    p.rotate(anglesDeg[i].toDouble());
    const int sy0 = qBound(0, int(h * (1.0 - qreal(i + 1) / nBones)), h - 1);
    const int sh = qMax(1, h / nBones);
    p.drawImage(QRectF(-w * 0.5, -segLen, w, segLen),
                m_rigSourceFrame, QRectF(0, sy0, w, sh));
    p.translate(0, -segLen);
  }
  p.end();
  emit canvasReset();
}

void MobileStudioBridge::applyTriangulatedMeshWarp(int cols, int rows, qreal dragX, qreal dragY) {
  if (m_frames.isEmpty())
    return;
  if (m_rigSourceFrame.isNull() || m_rigSourceFrameIdx != m_currentFrame) {
    m_rigSourceFrame = m_frames[m_currentFrame].copy();
    m_rigSourceFrameIdx = m_currentFrame;
    pushUndoSnapshot();
  }
  const int nx = qBound(2, cols, 16);
  const int ny = qBound(2, rows, 16);
  const int w = m_rigSourceFrame.width();
  const int h = m_rigSourceFrame.height();
  QVector<QPointF> srcV((nx + 1) * (ny + 1));
  QVector<QPointF> dstV((nx + 1) * (ny + 1));
  for (int j = 0; j <= ny; ++j) {
    for (int i = 0; i <= nx; ++i) {
      const qreal u = qreal(i) / nx;
      const qreal v = qreal(j) / ny;
      const QPointF s(u * w, v * h);
      const qreal dist = qHypot(u - 0.5, v - 0.5);
      const qreal wt = qMax<qreal>(0.0, 1.0 - dist * 2.0);
      srcV[j * (nx + 1) + i] = s;
      dstV[j * (nx + 1) + i] = s + QPointF(dragX * wt * 64.0, dragY * wt * 64.0);
    }
  }
  QImage &frame = m_frames[m_currentFrame];
  frame.fill(Qt::transparent);
  QPainter p(&frame);
  p.setRenderHint(QPainter::SmoothPixmapTransform, true);
  auto drawTri = [&](int i0, int i1, int i2) {
    const QPointF s0 = srcV[i0], s1 = srcV[i1], s2 = srcV[i2];
    const QPointF d0 = dstV[i0], d1 = dstV[i1], d2 = dstV[i2];
    const QTransform srcM(s1.x() - s0.x(), s1.y() - s0.y(),
                          s2.x() - s0.x(), s2.y() - s0.y(),
                          s0.x(), s0.y());
    bool invOk = false;
    const QTransform invSrc = srcM.inverted(&invOk);
    if (!invOk)
      return;
    const QTransform dstM(d1.x() - d0.x(), d1.y() - d0.y(),
                          d2.x() - d0.x(), d2.y() - d0.y(),
                          d0.x(), d0.y());
    QPainterPath clip;
    clip.moveTo(d0);
    clip.lineTo(d1);
    clip.lineTo(d2);
    clip.closeSubpath();
    p.save();
    p.setClipPath(clip);
    p.setTransform(invSrc * dstM, true);
    p.drawImage(0, 0, m_rigSourceFrame);
    p.restore();
  };
  for (int j = 0; j < ny; ++j) {
    for (int i = 0; i < nx; ++i) {
      const int a = j * (nx + 1) + i;
      const int b = a + 1;
      const int c = a + (nx + 1);
      const int d = c + 1;
      drawTri(a, b, d);
      drawTri(a, d, c);
    }
  }
  p.end();
  emit canvasReset();
}

QString MobileStudioBridge::saveVectorBinaryPli() {
  saveVectorSidecar();
  const QString dir = currentProjectDir() + QStringLiteral("/levels");
  QDir().mkpath(dir);
  const QString binPath = dir + QStringLiteral("/vectors.pli");
  QFile f(binPath);
  if (!f.open(QIODevice::WriteOnly))
    return QString();
  QByteArray buf;
  buf.append("T2DPLI01", 8);
  const quint32 count = quint32(m_bezierCurves.size());
  buf.append(reinterpret_cast<const char *>(&count), sizeof(count));
  for (const CubicSeg &seg : m_bezierCurves) {
    const float vals[9] = {
        float(seg.p0.x()), float(seg.p0.y()),
        float(seg.c1.x()), float(seg.c1.y()),
        float(seg.c2.x()), float(seg.c2.y()),
        float(seg.p1.x()), float(seg.p1.y()),
        float(seg.width),
    };
    buf.append(reinterpret_cast<const char *>(vals), sizeof(vals));
  }
  f.write(buf);
  f.close();
  mirrorSavedFileToPreferredFolder(binPath, QStringLiteral("levels"));
  return binPath;
}

QString MobileStudioBridge::saveColormapTlv() {
  if (m_frames.isEmpty())
    return QString();
  const QString dir = currentProjectDir() + QStringLiteral("/levels");
  QDir().mkpath(dir);
  const QString tlvPath = dir + QStringLiteral("/colormap.tlv");

  const QImage &src = m_frames[m_currentFrame];
  QVector<QRgb> palette{qRgba(0, 0, 0, 0)};
  QHash<QRgb, quint8> lookup;
  lookup.insert(qRgba(0, 0, 0, 0), 0);

  const int w = qMin(640, src.width());
  const int h = qMin(360, src.height());
  const QImage scaled = src.scaled(w, h, Qt::IgnoreAspectRatio, Qt::FastTransformation);
  QByteArray indices;
  indices.resize(w * h);

  for (int y = 0; y < h; ++y) {
    const QRgb *row = reinterpret_cast<const QRgb *>(scaled.constScanLine(y));
    for (int x = 0; x < w; ++x) {
      const QRgb px = (qAlpha(row[x]) < 16) ? qRgba(0, 0, 0, 0) : row[x];
      auto it = lookup.constFind(px);
      quint8 idx = 0;
      if (it != lookup.constEnd()) {
        idx = it.value();
      } else if (palette.size() < 255) {
        idx = quint8(palette.size());
        palette.append(px);
        lookup.insert(px, idx);
      }
      indices[y * w + x] = char(idx);
    }
  }

  QByteArray blob;
  blob.append("T2DTLV01", 8);
  const quint16 hdrVals[3] = {quint16(w), quint16(h), quint16(palette.size())};
  blob.append(reinterpret_cast<const char *>(hdrVals), sizeof(hdrVals));
  for (QRgb c : palette) {
    const quint32 rgba = quint32(c);
    blob.append(reinterpret_cast<const char *>(&rgba), sizeof(rgba));
  }
  blob.append(indices);

  QFile f(tlvPath);
  if (!f.open(QIODevice::WriteOnly))
    return QString();
  f.write(blob);
  f.close();
  mirrorSavedFileToPreferredFolder(tlvPath, QStringLiteral("levels"));
  return tlvPath;
}

QString MobileStudioBridge::loadExperimentalPluginManifest() {
  const QString appData = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
  const QStringList roots = {
      currentProjectDir() + QStringLiteral("/plugins"),
      appData + QStringLiteral("/synced_tree/plugins"),
      appData + QStringLiteral("/imported"),
  };
  for (const QString &r : roots) {
    if (!QDir(r).exists())
      continue;
    QDirIterator it(r, QStringList{QStringLiteral("*.t2dplugin.json")},
                    QDir::Files, QDirIterator::Subdirectories);
    if (it.hasNext()) {
      const QString fp = it.next();
      QFile f(fp);
      if (f.open(QIODevice::ReadOnly)) {
        const QJsonObject obj = QJsonDocument::fromJson(f.readAll()).object();
        const QString kernel = obj[QStringLiteral("kernel")].toString();
        const QString name = obj[QStringLiteral("name")].toString(QFileInfo(fp).baseName());
        if (!kernel.isEmpty()) {
          applyCustomShaderKernel(kernel);
          return QStringLiteral("Ran plugin: ") + name;
        }
      }
    }
  }
  return QStringLiteral("No *.t2dplugin.json found in plugins/");
}

void MobileStudioBridge::solveFabrikChain(qreal targetX, qreal targetY, int jointCount) {
  const int n = qBound(2, jointCount, 8);
  const QPointF rootPt(0.5, 0.72);
  const QPointF goalPt(qBound<qreal>(0.05, targetX, 0.95),
                       qBound<qreal>(0.05, targetY, 0.95));
  const qreal segLen = 0.45 / n;

  QVector<QPointF> joints(n + 1);
  for (int i = 0; i <= n; ++i)
    joints[i] = QPointF(rootPt.x(), rootPt.y() - i * segLen);

  for (int iter = 0; iter < 8; ++iter) {
    // Forward pass from tip to root
    joints[n] = goalPt;
    for (int i = n - 1; i >= 0; --i) {
      const QPointF d = joints[i] - joints[i + 1];
      const qreal len = qMax<qreal>(1e-5, qHypot(d.x(), d.y()));
      joints[i] = joints[i + 1] + d * (segLen / len);
    }
    // Backward pass anchored at root
    joints[0] = rootPt;
    for (int i = 1; i <= n; ++i) {
      const QPointF d = joints[i] - joints[i - 1];
      const qreal len = qMax<qreal>(1e-5, qHypot(d.x(), d.y()));
      joints[i] = joints[i - 1] + d * (segLen / len);
    }
  }

  QVariantList relAngles;
  qreal prevWorldDeg = -90.0;
  for (int i = 0; i < n; ++i) {
    const QPointF d = joints[i + 1] - joints[i];
    const qreal worldDeg = qRadiansToDegrees(qAtan2(d.y(), d.x()));
    relAngles.append(worldDeg - prevWorldDeg);
    prevWorldDeg = worldDeg;
  }
  applyBoneChain(relAngles);
}

void MobileStudioBridge::applyExperimentalMeshPin(
    qreal pinX, qreal pinY, qreal dragX, qreal dragY) {
  if (m_frames.isEmpty())
    return;
  if (m_rigSourceFrame.isNull() || m_rigSourceFrameIdx != m_currentFrame) {
    m_rigSourceFrame = m_frames[m_currentFrame].copy();
    m_rigSourceFrameIdx = m_currentFrame;
    pushUndoSnapshot();
  }
  const int nx = 8;
  const int ny = 8;
  const int w = m_rigSourceFrame.width();
  const int h = m_rigSourceFrame.height();
  const qreal px = qBound<qreal>(0.0, pinX, 1.0);
  const qreal py = qBound<qreal>(0.0, pinY, 1.0);

  QVector<QPointF> srcV((nx + 1) * (ny + 1));
  QVector<QPointF> dstV((nx + 1) * (ny + 1));
  for (int j = 0; j <= ny; ++j) {
    for (int i = 0; i <= nx; ++i) {
      const qreal u = qreal(i) / nx;
      const qreal v = qreal(j) / ny;
      const QPointF s(u * w, v * h);
      const qreal dist = qHypot(u - px, v - py);
      const qreal wt = qMax<qreal>(0.0, 1.0 - dist * 2.5);
      srcV[j * (nx + 1) + i] = s;
      dstV[j * (nx + 1) + i] = s + QPointF(dragX * wt * 72.0, dragY * wt * 72.0);
    }
  }

  QImage &frame = m_frames[m_currentFrame];
  frame.fill(Qt::transparent);
  QPainter p(&frame);
  p.setRenderHint(QPainter::SmoothPixmapTransform, true);
  auto drawTri = [&](int i0, int i1, int i2) {
    const QPointF s0 = srcV[i0], s1 = srcV[i1], s2 = srcV[i2];
    const QPointF d0 = dstV[i0], d1 = dstV[i1], d2 = dstV[i2];
    const QTransform srcM(s1.x() - s0.x(), s1.y() - s0.y(),
                          s2.x() - s0.x(), s2.y() - s0.y(),
                          s0.x(), s0.y());
    bool invOk = false;
    const QTransform invSrc = srcM.inverted(&invOk);
    if (!invOk)
      return;
    const QTransform dstM(d1.x() - d0.x(), d1.y() - d0.y(),
                          d2.x() - d0.x(), d2.y() - d0.y(),
                          d0.x(), d0.y());
    QPainterPath clip;
    clip.moveTo(d0);
    clip.lineTo(d1);
    clip.lineTo(d2);
    clip.closeSubpath();
    p.save();
    p.setClipPath(clip);
    p.setTransform(invSrc * dstM, true);
    p.drawImage(0, 0, m_rigSourceFrame);
    p.restore();
  };
  for (int j = 0; j < ny; ++j) {
    for (int i = 0; i < nx; ++i) {
      const int a = j * (nx + 1) + i;
      const int b = a + 1;
      const int c = a + (nx + 1);
      const int d = c + 1;
      drawTri(a, b, d);
      drawTri(a, d, c);
    }
  }
  p.end();
  emit canvasReset();
}

#include "SheetItem.h"

#include <QPainter>

namespace {
QImage tintOnionLayer(const QImage &src, const QColor &tint) {
  QImage tinted(src.size(), QImage::Format_ARGB32_Premultiplied);
  tinted.fill(Qt::transparent);
  QPainter p(&tinted);
  p.drawImage(0, 0, src);
  p.setCompositionMode(QPainter::CompositionMode_SourceIn);
  p.fillRect(tinted.rect(), tint);
  p.end();
  return tinted;
}

QRect computeInkBounds(const QImage &img) {
  if (img.isNull())
    return QRect();
  int minX = img.width();
  int minY = img.height();
  int maxX = -1;
  int maxY = -1;
  for (int y = 0; y < img.height(); y += 2) {
    const QRgb *line = reinterpret_cast<const QRgb *>(img.constScanLine(y));
    for (int x = 0; x < img.width(); x += 2) {
      if (qAlpha(line[x]) > 10) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < minX || maxY < minY)
    return QRect();
  return QRect(QPoint(minX, minY), QPoint(maxX, maxY));
}
}  // namespace

SheetItem::SheetItem(QQuickItem *parent) : QQuickPaintedItem(parent) {
  setRenderTarget(QQuickPaintedItem::Image);
  setOpaquePainting(false);
}

void SheetItem::setStudio(MobileStudioBridge *studio) {
  if (m_studio == studio)
    return;
  if (m_studio)
    disconnect(m_studio, nullptr, this, nullptr);
  m_studio = studio;
  if (m_studio) {
    m_studio->ensureSurfaceSize(QSize(1280, 720));
    connect(m_studio, &MobileStudioBridge::canvasDirty, this,
            [this](const QRect &) { update(boundingRect().toAlignedRect()); });
    connect(m_studio, &MobileStudioBridge::canvasReset, this,
            [this]() { update(); });
    connect(m_studio, &MobileStudioBridge::symmetryEnabledChanged, this,
            [this]() { update(); });
    connect(m_studio, &MobileStudioBridge::perspectiveGridChanged, this,
            [this]() { update(); });
  }
  emit studioChanged();
  update();
}

void SheetItem::setShowGrid(bool show) {
  if (m_showGrid == show)
    return;
  m_showGrid = show;
  emit showGridChanged();
  update();
}

void SheetItem::setShowSafeArea(bool v) {
  if (m_showSafeArea == v)
    return;
  m_showSafeArea = v;
  emit overlayChanged();
  update();
}

void SheetItem::setRuleOfThirds(bool v) {
  if (m_ruleOfThirds == v)
    return;
  m_ruleOfThirds = v;
  emit overlayChanged();
  update();
}

void SheetItem::setGoldenRatio(bool v) {
  if (m_goldenRatio == v)
    return;
  m_goldenRatio = v;
  emit overlayChanged();
  update();
}

void SheetItem::setFieldGuide(bool v) {
  if (m_fieldGuide == v)
    return;
  m_fieldGuide = v;
  emit overlayChanged();
  update();
}

void SheetItem::setSceneOverlay(bool v) {
  if (m_sceneOverlay == v)
    return;
  m_sceneOverlay = v;
  emit overlayChanged();
  update();
}

void SheetItem::setShowCameraBox(bool v) {
  if (m_showCameraBox == v)
    return;
  m_showCameraBox = v;
  emit overlayChanged();
  update();
}

void SheetItem::setShowCameraBg(bool v) {
  if (m_showCameraBg == v)
    return;
  m_showCameraBg = v;
  emit overlayChanged();
  update();
}

void SheetItem::setShowRasterBounds(bool v) {
  if (m_showRasterBounds == v)
    return;
  m_showRasterBounds = v;
  emit overlayChanged();
  update();
}

void SheetItem::geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) {
  QQuickPaintedItem::geometryChange(newGeometry, oldGeometry);
  if (m_studio && newGeometry.width() >= 1.0 && newGeometry.height() >= 1.0 &&
      newGeometry.size() != oldGeometry.size()) {
    m_studio->ensureSurfaceSize(QSize(1280, 720));
    update();
  }
}

void SheetItem::paint(QPainter *painter) {
  const QRectF r = boundingRect();
  if (m_showCameraBg) {
    painter->fillRect(r, QColor(QStringLiteral("#FFFDF7")));
  } else {
    painter->fillRect(r, QColor(42, 42, 42, 220));
  }

  if (m_studio) {
    if (m_studio->onionPrevEnabled()) if (const QImage *prev = m_studio->prevImage()) {
      painter->save();
      painter->setOpacity(0.42);
      painter->drawImage(r, tintOnionLayer(*prev, QColor(QStringLiteral("#D9383A"))));
      painter->restore();
    }
    if (m_studio->onionNextEnabled()) if (const QImage *next = m_studio->nextImage()) {
      painter->save();
      painter->setOpacity(0.38);
      painter->drawImage(r, tintOnionLayer(*next, QColor(QStringLiteral("#2B9348"))));
      painter->restore();
    }

    const QImage &cur = m_studio->currentImage();
    painter->drawImage(r, cur);

    if (m_showRasterBounds && !cur.isNull()) {
      const QRect ink = computeInkBounds(cur);
      if (!ink.isEmpty()) {
        const qreal sx = r.width() / qMax(1, cur.width());
        const qreal sy = r.height() / qMax(1, cur.height());
        painter->save();
        painter->setPen(QPen(QColor(138, 180, 232, 210), 1.0, Qt::DashLine));
        painter->drawRect(QRectF(ink.x() * sx, ink.y() * sy, ink.width() * sx, ink.height() * sy));
        painter->restore();
      }
    }

    if (m_studio->symmetryEnabled()) {
      painter->save();
      painter->setPen(QPen(QColor(196, 122, 183, 185), 1.2));
      painter->drawLine(QPointF(r.center().x(), 0), QPointF(r.center().x(), r.height()));
      painter->restore();
    }

    if (m_studio->perspectiveGrid()) {
      painter->save();
      painter->setPen(QPen(QColor(196, 122, 183, 145), 1.0));
      const QPointF vp(r.center().x(), r.height() * 0.42);
      for (int i = -4; i <= 4; ++i)
        painter->drawLine(vp, QPointF(r.center().x() + i * r.width() * 0.25, r.height()));
      painter->drawLine(QPointF(0, vp.y()), QPointF(r.width(), vp.y()));
      painter->restore();
    }
  }

  if (m_showSafeArea) {
    painter->save();
    painter->setPen(QPen(QColor(186, 56, 56, 210), 1.0, Qt::DashLine));
    painter->drawRect(r.adjusted(r.width() * 0.05, r.height() * 0.05,
                                 -r.width() * 0.05, -r.height() * 0.05));
    painter->drawRect(r.adjusted(r.width() * 0.10, r.height() * 0.10,
                                 -r.width() * 0.10, -r.height() * 0.10));
    painter->restore();
  }

  if (m_showGrid) {
    painter->save();
    if (m_ruleOfThirds) {
      painter->setPen(QPen(QColor(196, 122, 183, 175), 1.0));
      painter->drawLine(QPointF(r.width() / 3.0, 0), QPointF(r.width() / 3.0, r.height()));
      painter->drawLine(QPointF(r.width() * 2.0 / 3.0, 0), QPointF(r.width() * 2.0 / 3.0, r.height()));
      painter->drawLine(QPointF(0, r.height() / 3.0), QPointF(r.width(), r.height() / 3.0));
      painter->drawLine(QPointF(0, r.height() * 2.0 / 3.0), QPointF(r.width(), r.height() * 2.0 / 3.0));
    }
    if (m_goldenRatio) {
      painter->setPen(QPen(QColor(217, 155, 67, 165), 1.0, Qt::DashLine));
      const qreal g1 = 0.381966;
      const qreal g2 = 1.0 - g1;
      painter->drawLine(QPointF(r.width() * g1, 0), QPointF(r.width() * g1, r.height()));
      painter->drawLine(QPointF(r.width() * g2, 0), QPointF(r.width() * g2, r.height()));
      painter->drawLine(QPointF(0, r.height() * g1), QPointF(r.width(), r.height() * g1));
      painter->drawLine(QPointF(0, r.height() * g2), QPointF(r.width(), r.height() * g2));
    }
    if (m_fieldGuide) {
      painter->setPen(QPen(QColor(130, 145, 165, 110), 0.8));
      for (int i = 1; i < 6; ++i) {
        painter->drawLine(QPointF(r.width() * i / 6.0, 0), QPointF(r.width() * i / 6.0, r.height()));
        painter->drawLine(QPointF(0, r.height() * i / 6.0), QPointF(r.width(), r.height() * i / 6.0));
      }
    }
    painter->restore();
  }

  // Camera Box controls the center registration X as well as the red camera border
  if (m_showCameraBox) {
    painter->save();
    painter->setPen(QPen(QColor(186, 56, 56, 200), 1.0, Qt::DashLine));
    const QPointF c = r.center();
    painter->drawLine(QPointF(c.x() - 16.0, c.y() - 9.0), QPointF(c.x() + 16.0, c.y() + 9.0));
    painter->drawLine(QPointF(c.x() + 16.0, c.y() - 9.0), QPointF(c.x() - 16.0, c.y() + 9.0));
    painter->restore();
  }
}

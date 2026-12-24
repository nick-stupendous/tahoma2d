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

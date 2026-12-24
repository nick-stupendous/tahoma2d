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

#pragma once

#include "MobileStudioBridge.h"
#include <QQuickPaintedItem>

class SheetItem : public QQuickPaintedItem {
  Q_OBJECT
  Q_PROPERTY(MobileStudioBridge *studio READ studio WRITE setStudio NOTIFY studioChanged)
  Q_PROPERTY(bool showGrid READ showGrid WRITE setShowGrid NOTIFY showGridChanged)
  Q_PROPERTY(bool showSafeArea READ showSafeArea WRITE setShowSafeArea NOTIFY overlayChanged)
  Q_PROPERTY(bool ruleOfThirds READ ruleOfThirds WRITE setRuleOfThirds NOTIFY overlayChanged)
  Q_PROPERTY(bool goldenRatio READ goldenRatio WRITE setGoldenRatio NOTIFY overlayChanged)
  Q_PROPERTY(bool fieldGuide READ fieldGuide WRITE setFieldGuide NOTIFY overlayChanged)
  Q_PROPERTY(bool sceneOverlay READ sceneOverlay WRITE setSceneOverlay NOTIFY overlayChanged)
  Q_PROPERTY(bool showCameraBox READ showCameraBox WRITE setShowCameraBox NOTIFY overlayChanged)
  Q_PROPERTY(bool showCameraBg READ showCameraBg WRITE setShowCameraBg NOTIFY overlayChanged)
  Q_PROPERTY(bool showRasterBounds READ showRasterBounds WRITE setShowRasterBounds NOTIFY overlayChanged)

public:
  explicit SheetItem(QQuickItem *parent = nullptr);

  MobileStudioBridge *studio() const { return m_studio; }
  void setStudio(MobileStudioBridge *studio);
  bool showGrid() const { return m_showGrid; }
  void setShowGrid(bool show);
  bool showSafeArea() const { return m_showSafeArea; }
  void setShowSafeArea(bool v);
  bool ruleOfThirds() const { return m_ruleOfThirds; }
  void setRuleOfThirds(bool v);
  bool goldenRatio() const { return m_goldenRatio; }
  void setGoldenRatio(bool v);
  bool fieldGuide() const { return m_fieldGuide; }
  void setFieldGuide(bool v);
  bool sceneOverlay() const { return m_sceneOverlay; }
  void setSceneOverlay(bool v);
  bool showCameraBox() const { return m_showCameraBox; }
  void setShowCameraBox(bool v);
  bool showCameraBg() const { return m_showCameraBg; }
  void setShowCameraBg(bool v);
  bool showRasterBounds() const { return m_showRasterBounds; }
  void setShowRasterBounds(bool v);

  void paint(QPainter *painter) override;

signals:
  void studioChanged();
  void showGridChanged();
  void overlayChanged();

protected:
  void geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) override;

private:
  MobileStudioBridge *m_studio = nullptr;
  bool m_showGrid = false;
  bool m_showSafeArea = false;
  bool m_ruleOfThirds = true;
  bool m_goldenRatio = false;
  bool m_fieldGuide = false;
  bool m_sceneOverlay = true;
  bool m_showCameraBox = true;
  bool m_showCameraBg = true;
  bool m_showRasterBounds = false;
};

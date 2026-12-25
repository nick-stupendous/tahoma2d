#pragma once

#include <QColor>
#include <QImage>
#include <QObject>
#include <QPointF>
#include <QSize>
#include <QString>
#include <QTimer>
#include <QVector>
#include <memory>

#ifdef TAHOMA_HAS_ENGINE
class ToonzScene;
class TXshSimpleLevel;
#endif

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
  Q_PROPERTY(QString scenePath READ scenePath NOTIFY scenePathChanged)

public:
  explicit MobileStudioBridge(QObject *parent = nullptr);
  ~MobileStudioBridge() override;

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

  QString scenePath() const { return m_scenePath; }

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
  Q_INVOKABLE bool saveScene(const QString &tnzPath = QString());
  Q_INVOKABLE bool loadScene(const QString &tnzPath);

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
  void scenePathChanged();
  void canvasDirty(const QRect &dirtyRect);
  void canvasReset();

private:
  QImage makeBlankFrame() const;
  void pushUndoSnapshot();
  void initEngineScene();
  void syncEngineFrameToImage(int frameIndex);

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
  QVector<QPointF> m_activeStrokePts;
  QVector<QImage> m_frames;
  QVector<QImage> m_undoStack;
  QVector<QImage> m_redoStack;
  QString m_scenePath;
  QTimer m_playTimer;

#ifdef TAHOMA_HAS_ENGINE
  std::unique_ptr<ToonzScene> m_scene;
  TXshSimpleLevel *m_level = nullptr;
#endif
};

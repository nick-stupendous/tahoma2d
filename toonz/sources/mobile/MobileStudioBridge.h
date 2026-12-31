#include <QStringList>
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
  Q_PROPERTY(bool symmetryEnabled READ symmetryEnabled WRITE setSymmetryEnabled NOTIFY symmetryEnabledChanged)
  Q_PROPERTY(bool perspectiveGrid READ perspectiveGrid WRITE setPerspectiveGrid NOTIFY perspectiveGridChanged)
  Q_PROPERTY(qreal brushHardness READ brushHardness WRITE setBrushHardness NOTIFY brushOptionsChanged)
  Q_PROPERTY(qreal brushSmooth READ brushSmooth WRITE setBrushSmooth NOTIFY brushOptionsChanged)
  Q_PROPERTY(qreal brushOpacityMax READ brushOpacityMax WRITE setBrushOpacityMax NOTIFY brushOptionsChanged)
  Q_PROPERTY(bool paintBehind READ paintBehind WRITE setPaintBehind NOTIFY brushOptionsChanged)
  Q_PROPERTY(bool lockAlpha READ lockAlpha WRITE setLockAlpha NOTIFY brushOptionsChanged)
  Q_PROPERTY(bool onionPrevEnabled READ onionPrevEnabled WRITE setOnionPrevEnabled NOTIFY onionSkinChanged)
  Q_PROPERTY(bool onionNextEnabled READ onionNextEnabled WRITE setOnionNextEnabled NOTIFY onionSkinChanged)
  Q_PROPERTY(QStringList columnNames READ columnNames NOTIFY columnsChanged)
  Q_PROPERTY(QVariantList columnVisibleList READ columnVisibleList NOTIFY columnsChanged)
  Q_PROPERTY(QVariantList columnOpacityList READ columnOpacityList NOTIFY columnsChanged)
  Q_PROPERTY(QStringList columnBlendModeList READ columnBlendModeList NOTIFY columnsChanged)
  Q_PROPERTY(QStringList lipSyncCues READ lipSyncCues NOTIFY lipSyncChanged)
  Q_PROPERTY(QStringList loadedFontFamilies READ loadedFontFamilies NOTIFY loadedFontsChanged)
  Q_PROPERTY(QString activeFontFamily READ activeFontFamily WRITE setActiveFontFamily NOTIFY loadedFontsChanged)
  Q_PROPERTY(bool penOnly READ penOnly WRITE setPenOnly NOTIFY penOnlyChanged)
  Q_PROPERTY(QString scenePath READ scenePath NOTIFY scenePathChanged)
  Q_PROPERTY(QString currentProject READ currentProject NOTIFY projectsChanged)
  Q_PROPERTY(QString currentProjectDir READ currentProjectDir NOTIFY projectsChanged)
  Q_PROPERTY(QStringList projects READ projects NOTIFY projectsChanged)
  Q_PROPERTY(QStringList projectScenes READ projectScenes NOTIFY projectsChanged)
  Q_PROPERTY(QString browsePath READ browsePath NOTIFY browseChanged)
  Q_PROPERTY(QStringList browseEntries READ browseEntries NOTIFY browseChanged)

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
  bool symmetryEnabled() const { return m_symmetryEnabled; }
  void setSymmetryEnabled(bool enabled);
  bool perspectiveGrid() const { return m_perspectiveGrid; }
  void setPerspectiveGrid(bool enabled);
  qreal brushHardness() const { return m_brushHardness; }
  void setBrushHardness(qreal v);
  qreal brushSmooth() const { return m_brushSmooth; }
  void setBrushSmooth(qreal v);
  qreal brushOpacityMax() const { return m_brushOpacityMax; }
  void setBrushOpacityMax(qreal v);
  bool paintBehind() const { return m_paintBehind; }
  void setPaintBehind(bool v);
  bool lockAlpha() const { return m_lockAlpha; }
  void setLockAlpha(bool v);

  bool penOnly() const { return m_penOnly; }
  void setPenOnly(bool enabled);

  QString scenePath() const { return m_scenePath; }

  void ensureSurfaceSize(const QSize &size);
  const QImage &currentImage() const;
  const QImage *prevImage() const;
  const QImage *nextImage() const;
  QImage frameImageAt(int index) const;

  Q_INVOKABLE void beginStroke(qreal x, qreal y);
  Q_INVOKABLE void appendPoint(qreal x, qreal y);
  Q_INVOKABLE void endStroke();
  Q_INVOKABLE void undo();
  Q_INVOKABLE void redo();
  Q_INVOKABLE void addFrame();
  Q_INVOKABLE void togglePlay();
  Q_INVOKABLE bool saveScene(const QString &tnzPath = QString());
  Q_INVOKABLE bool loadScene(const QString &tnzPath);
  QString currentProject() const { return m_currentProject; }
  QStringList projects() const;
  QStringList projectScenes() const;
  Q_INVOKABLE void selectProject(const QString &name);
  Q_INVOKABLE void createProject(const QString &name);
  Q_INVOKABLE bool createNewScene(const QString &name, int fps = 24);
  Q_INVOKABLE bool openProjectScene(const QString &name);
  QString currentProjectDir() const { return m_projectsRoot + QLatin1Char('/') + m_currentProject; }
  Q_INVOKABLE bool openProjectDirectory(const QString &dirUrlOrPath);
  QString browsePath() const { return m_browsePath; }
  QStringList browseEntries() const;
  Q_INVOKABLE void setBrowsePath(const QString &path);
  Q_INVOKABLE bool activateBrowseEntry(const QString &entry);
  Q_INVOKABLE void pickSystemFolder();
  Q_INVOKABLE void pickSystemSceneFile();
  Q_INVOKABLE void requestRuntimePermissions();
  Q_INVOKABLE void openPermissionSettings();
  Q_INVOKABLE void placeTextAt(qreal x, qreal y, const QString &text,
                             const QString &fontFamily = QString(),
                             int fontSize = 36,
                             bool bold = false,
                             bool italic = false);
  Q_INVOKABLE void pickFontFile();
  Q_INVOKABLE void movePlacedText(qreal x, qreal y, int fontSize);
  Q_INVOKABLE void movePlacedImage(qreal normX, qreal normY, qreal scale = 1.0);
  Q_INVOKABLE bool hasPlacedImage() const { return !m_placedImage.isNull() && m_imageFrameIdx == m_currentFrame; }
  QStringList loadedFontFamilies() const { return m_loadedFonts; }
  QString activeFontFamily() const { return m_activeFont; }
  void setActiveFontFamily(const QString &family);
  Q_INVOKABLE QString pollImportedFile();
  Q_INVOKABLE QStringList recentSceneFiles();
  Q_INVOKABLE QString lastSavedScene();
  Q_INVOKABLE void resizeSelectionRegion(qreal nx, qreal ny, qreal nw, qreal nh, qreal newW, qreal newH);
  Q_INVOKABLE void deleteFrameRange(int fromFrame1Based, int toFrame1Based);
  Q_INVOKABLE void duplicateFrameRange(int fromFrame1Based, int toFrame1Based, int repeatCount = 1);
  Q_INVOKABLE void clearRecentSceneFiles();
  Q_INVOKABLE QStringList recentLevelFiles();
  Q_INVOKABLE void clearRecentLevelFiles();
  Q_INVOKABLE QStringList recentProjects();
  Q_INVOKABLE void clearRecentProjects();
  Q_INVOKABLE void clearCacheFolder();
  Q_INVOKABLE void resetNewScene();
  Q_INVOKABLE QString exportMp4(const QVariantList &holds);
  Q_INVOKABLE QString exportGif(const QVariantList &holds);
  Q_INVOKABLE QString toggleMicRecording();
  Q_INVOKABLE bool isMicRecording() const { return m_micRecording; }
  Q_INVOKABLE QString runToonzScript(const QString &scriptPathOrCode);
  Q_INVOKABLE void addColumnLayer(const QString &name);
  Q_INVOKABLE void compositeColumnsAndFx(const QString &fxName);
  Q_INVOKABLE void processVectorLevel(const QString &op);
  Q_INVOKABLE void moveBezierHandle(int curveIdx, int handleIdx, qreal normX, qreal normY);
  Q_INVOKABLE void applyBoneRotate(qreal pivotX, qreal pivotY, qreal angleDeg);
  Q_INVOKABLE void applyPlasticWarp(qreal dragX, qreal dragY, qreal radiusNorm);
  Q_INVOKABLE void setColumnVisible(int idx, bool visible);
  Q_INVOKABLE void setColumnOpacity(int idx, qreal opacity);
  Q_INVOKABLE void setColumnBlendMode(int idx, const QString &mode);
  Q_INVOKABLE void moveColumnOrder(int fromIdx, int toIdx);
  Q_INVOKABLE void resetRigSource();
  Q_INVOKABLE void setRigKeyframe(int frameIdx, qreal angleDeg, qreal warpX, qreal warpY);
  Q_INVOKABLE void applyRigTimelineInterpolation();
  Q_INVOKABLE QVariantList audioWaveformPeaks(int buckets);
  Q_INVOKABLE QString saveVectorSidecar();
  Q_INVOKABLE bool loadVectorSidecar();
  Q_INVOKABLE void solveTwoBoneIk(qreal targetX, qreal targetY, qreal upperLen, qreal lowerLen);
  Q_INVOKABLE QString mixAudioTracks(const QStringList &paths);
  Q_INVOKABLE QString mixProjectAudioClips();
  Q_INVOKABLE void applyBoneChain(const QVariantList &anglesDeg);
  Q_INVOKABLE void applyTriangulatedMeshWarp(int cols, int rows, qreal dragX, qreal dragY);
  Q_INVOKABLE QString saveVectorBinaryPli();
  Q_INVOKABLE QString saveColormapTlv();
  Q_INVOKABLE QString loadExperimentalPluginManifest();
  Q_INVOKABLE void solveFabrikChain(qreal targetX, qreal targetY, int jointCount);
  Q_INVOKABLE void applyExperimentalMeshPin(qreal pinX, qreal pinY, qreal dragX, qreal dragY);
  QStringList columnBlendModeList() const;
  Q_INVOKABLE void applyCustomShaderKernel(const QString &jsBody);
  Q_INVOKABLE void captureCameraFrame();
  Q_INVOKABLE void connectFxNode(const QString &fromNode, const QString &toNode, const QString &fxName);
  Q_INVOKABLE void setAudioEdit(qreal trimStartSec, qreal trimEndSec, qreal gain);
  Q_INVOKABLE QStringList analyzeAudioLipSync();
  QStringList columnNames() const { return m_columnNames; }
  QVariantList columnVisibleList() const;
  QVariantList columnOpacityList() const;
  Q_INVOKABLE QString renderBatchRange(int startFrame, int endFrame, const QString &format);
  QStringList lipSyncCues() const { return m_lipSyncCues; }
  Q_INVOKABLE void setTargetFrameCount(int count);
  Q_INVOKABLE QString saveSceneVersion();
  Q_INVOKABLE QString saveSceneNamed(const QString &baseName);
  Q_INVOKABLE void applyFrameEffect(const QString &effectName);
  Q_INVOKABLE void reorderFrames(const QString &mode);
  bool onionPrevEnabled() const { return m_onionPrev; }
  void setOnionPrevEnabled(bool v);
  bool onionNextEnabled() const { return m_onionNext; }
  void setOnionNextEnabled(bool v);
  Q_INVOKABLE QString exportFormat(const QString &kind, const QVariantList &holds);
  Q_INVOKABLE void copyCurrentFrame();
  Q_INVOKABLE void cutCurrentFrame();
  Q_INVOKABLE void pasteFrame(bool insertNew, bool beforeCurrent);
  Q_INVOKABLE void clearCurrentFrame();
  Q_INVOKABLE void removeCurrentFrame();
  Q_INVOKABLE void insertBlankFrame(bool beforeCurrent);

signals:
  void activeToolChanged();
  void brushColorChanged();
  void brushSizeChanged();
  void currentFrameChanged();
  void frameCountChanged();
  void fpsChanged();
  void playingChanged();
  void onionSkinChanged();
  void columnsChanged();
  void lipSyncChanged();
  void symmetryEnabledChanged();
  void perspectiveGridChanged();
  void brushOptionsChanged();
  void loadedFontsChanged();
  void penOnlyChanged();
  void scenePathChanged();
  void projectsChanged();
  void browseChanged();
  void canvasDirty(const QRect &dirtyRect);
  void canvasReset();

private:
  QImage makeBlankFrame() const;
  void pushUndoSnapshot();
  void initEngineScene();
  void syncEngineFrameToImage(int frameIndex);

  QSize m_surfaceSize = QSize(720, 1600);
  QString m_activeTool = QStringLiteral("brush");
  QColor m_brushColor = QColor(0, 0, 0, 255);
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
  QString m_projectsRoot;
  QString m_currentProject;
  QString m_browsePath;
  bool m_symmetryEnabled = false;
  bool m_perspectiveGrid = false;
  qreal m_brushHardness = 100.0;
  qreal m_brushSmooth = 0.0;
  qreal m_brushOpacityMax = 100.0;
  bool m_paintBehind = false;
  bool m_lockAlpha = false;
  bool m_onionPrev = true;
  bool m_onionNext = true;
  bool m_micRecording = false;
  qint64 m_lastEmitMs = 0;
  QString m_activeAudioFile;
  QVector<QPolygonF> m_vectorStrokes;
  QStringList m_columnNames = {QStringLiteral("Col1")};
  QVector<QImage> m_columnLayers;
  QVector<bool> m_columnVisible = {true};
  QVector<qreal> m_columnOpacity = {1.0};
  QStringList m_columnBlendModes = {QStringLiteral("Normal")};
  QImage m_rigSourceFrame;
  int m_rigSourceFrameIdx = -1;
  struct RigKey { int frame = 0; qreal angle = 0.0; qreal wx = 0.0; qreal wy = 0.0; };
  QVector<RigKey> m_rigKeys;
  struct CubicSeg { QPointF p0, c1, c2, p1; qreal width = 3.0; };
  QVector<CubicSeg> m_bezierCurves;
  qreal m_audioTrimStartSec = 0.0;
  qreal m_audioTrimEndSec = 0.0;
  qreal m_audioGain = 1.0;
  QStringList m_lipSyncCues;
  QString m_activeFxLink = QStringLiteral("Col1 -> Output");
  QStringList m_loadedFonts = {QStringLiteral("Sans Serif"), QStringLiteral("Serif"), QStringLiteral("Monospace")};
  QString m_activeFont = QStringLiteral("Sans Serif");
  QImage m_clipboardFrame;
  QImage m_preTextSnapshot;
  QImage m_preImageSnapshot;
  QImage m_placedImage;
  int m_imageFrameIdx = -1;
  QPointF m_placedImagePos = QPointF(0.5, 0.5);
  int m_textFrameIdx = -1;
  QString m_placedText;
  QString m_placedFont;
  int m_placedSize = 42;
  bool m_placedBold = false;
  bool m_placedItalic = false;
  QTimer m_playTimer;

#ifdef TAHOMA_HAS_ENGINE
  std::unique_ptr<ToonzScene> m_scene;
  TXshSimpleLevel *m_level = nullptr;
#endif
};

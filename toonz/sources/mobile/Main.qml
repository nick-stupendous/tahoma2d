import QtQuick
import QtQuick.Controls
import TahomaMobile

ApplicationWindow {
  id: root
  property double lastPaintMs: 0
  property real lastPaintMoveX: -999
  property real lastPaintMoveY: -999
  property string activeVectorPreset: "Plain"
  property string activeTexturePreset: "none"
  property string activeRasterPreset: "brush"
  property bool autopaintLines: false
  property int styleAlpha: 255
  property string styleEditorTab: "Color"
  property real hexVal: 0.15
  property real hexSat: 0.0
  property real hexHue: 0.0
  property bool pinchActive: false
  property double lastStrokeStartMs: 0
  property real openMenuAnchorX: 4.0
  property real openMenuAnchorRight: 64.0
  property bool experimentalLabsEnabled: false
  property var waveformBars: []
  property string activeRigMode: ""
  property real rigPtX: 0.45
  property real rigPtY: 0.35
  property int rigBezierHandle: 1
  property string selectedFxEffect: "Brightness and Contrast..."
  property bool studioGraphModalOpen: false
  property real playAccumMs: 0.0
  property real lastPlayTickMs: 0.0
  property string flashMenuRow: ""
  Timer {
    id: overlayFlashTimer
    interval: 120
    repeat: false
    onTriggered: root.flashMenuRow = ""
  }
  property bool shortcutsModalOpen: false
  property bool preferencesModalOpen: false
  property string pressedMenuKey: ""
  property var pendingMenuCallback: null
  property string statusBanner: ""
  property string openMenu: ""
  property string openSubmenu: ""
  property bool typePromptOpen: false
  property bool cameraSettingsOpen: false
  property bool saveAsModalOpen: false
  property bool runScriptModalOpen: false
  property string scriptFolder: "Library"
  property bool scriptListView: true
  property string scriptFileName: ""
  property var scriptHistory: ["Library"]
  property int scriptHistoryIdx: 0

  property bool sceneSettingsOpen: false
  property string camName: "Camera1"
  property int camWidthPx: 1920
  property int camHeightPx: 1080
  property int bgR: 255
  property int bgG: 255
  property int bgB: 255
  property int bgA: 0
  property int fieldGuideSz: 16
  property int imgSubsample: 1
  property int tlvSubsample: 1
  property int markerInterval: 6
  property int startFrameNum: 1
  property bool colFilterEnabled: false
  property int overlayOpacityVal: 100
  property string overlayImagePath: ""

  property int typeFontSize: 42
  property bool typeBold: false
  property bool typeItalic: false
  property real typeTargetX: 0.5
  property real typeTargetY: 0.5
  width: 420
  height: 860
  visible: true
  title: "Tahoma2D Mobile"
  color: "#2B2B2B"

  property bool showAtStartup: true
  property bool startupOpen: false
  property int startupTab: 0
  property bool autoSaveEnabled: true
  property int autoSaveMinutes: 1
  property bool newProjectOpen: false

  readonly property bool isLandscape: width > height
  property int stopMotionTab: 0
  property bool smTimeLapse: false
  property int smIntervalSec: 10
  property bool smNumpad: false
  property bool smPlaySound: false
  property int smReviewSec: 1
  property bool smBlackout: false
  property bool smScreen1: false
  property bool smOverlayFrame: false
  property int smLightR: 0
  property int smLightG: 0
  property int smLightB: 0
  property int smMotionPathCount: 0
  property string smLevelName: "A"
  property int levelNameIndex: 0

  function levelNameForIndex(idx) {
    const safe = Math.max(0, Math.floor(idx))
    if (safe < 26)
      return String.fromCharCode(65 + safe)
    return String(safe - 25)
  }

  function currentLevelName() {
    return root.levelNameForIndex(root.levelNameIndex)
  }

  function nextLevelName() {
    root.levelNameIndex += 1
    root.smLevelName = root.currentLevelName()
  }


  property int stopMotionOpacity: 80
  property int stopMotionExpose: 1
  property bool stopMotionLive: false
  property string fxMode: "select"
  property real fxZoom: 1.0
  property bool fxNodesMaximized: false
  property string fxSearch: ""
  property string fnInterp: "Constant"
  property int fnFrom: 1
  property int fnTo: 12
  property int fnStep: 1
  property var historyEntries: ["Scene opened (untitled1)"]

  property string activeRoom: "2D"
  property bool layoutLocked: false
  property real viewerZoom: 1.0
  property real viewerPanX: 0.0
  property real viewerPanY: 0.0
  property real viewerAngle: 0.0
  property real angleOrigin: 0.0
  property real dragStartX: 0.0
  property real dragStartY: 0.0
  property real panOriginX: 0.0
  property real panOriginY: 0.0
  property bool flipH: false
  property bool flipV: false
  property bool audioMuted: false
  property bool pingPong: false
  property bool colVisible: true
  property bool colLocked: false
  property var keyframes: ({})

  function formatTimecode(frameIdx) {
    const fpsVal = Math.max(1, appStudio.fps)
    const totalSec = Math.floor(frameIdx / fpsVal)
    const mins = Math.floor(totalSec / 60)
    const secs = totalSec % 60
    const rem = (frameIdx % fpsVal) + 1
    const p2 = (v) => (v < 10 ? "0" + v : String(v))
    return "00:" + p2(mins) + ":" + p2(secs) + "  " + rem
  }

  function currentSceneName() {
    const p = appStudio.scenePath || ""
    if (!p.length)
      return "untitled"
    const base = p.split("/").pop()
    return base.replace(/\.tnz$/i, "")
  }

  property string valueDialogMode: ""
  property bool paletteOpen: false
  property bool overflowToolsOpen: false
  property int styleTab: 0
  property bool stripOpen: true
  property bool drawerOpen: true
  property bool gridVisible: false
  property real brushSizeMin: 1.0
  property real brushOpacityMin: 0.0
  property int activePresetIdx: 0
  property var brushPresets: [
    { name: "<custom>", min: 1.0, max: 8.27, hard: 100, smooth: 0, opMin: 0, opMax: 100 },
    { name: "Ink", min: 1.0, max: 5.0, hard: 100, smooth: 25, opMin: 0, opMax: 100 },
    { name: "Pencil", min: 0.8, max: 3.5, hard: 65, smooth: 15, opMin: 10, opMax: 85 },
    { name: "Marker", min: 4.0, max: 14.0, hard: 90, smooth: 20, opMin: 20, opMax: 90 }
  ]

  property bool safeAreaVisible: false
  property var viewChecks: ({
    "Table": false,
    "Camera Box": true,
    "Camera BG Color": true,
    "Raster Bounding Box": false,
    "Ruler": true,
    "Transparency Check": false,
    "Ink Check": false,
    "Ink#1 Check": false,
    "Paint Check": false,
    "Inks Only": false,
    "Black BG Check": false,
    "Fill Check": false,
    "Gap Check": false,
    "Light Table": false,
    "Shift and Trace": false,
    "Show Shift Origin": false,
    "Edit Shift": false,
    "No Shift": false,
    "Current Drawing On Top": false,
    "Vector Guided Tweening": false,
    "Visualize Vector As Raster": false,
    "Show Status Bar": true,
    "Toggle Transparency": false
  })

  function isViewItemChecked(label) {
    if (label === "Symmetry Guide")
      return appStudio.symmetryEnabled
    if (label === "Perspective Grids")
      return appStudio.perspectiveGrid
    if (label === "Safe Area")
      return root.safeAreaVisible
    if (label === "Grids and Overlays")
      return root.gridVisible
    if (label === "Guide")
      return root.optSceneOverlay
    return !!root.viewChecks[label]
  }

  function isViewItemCheckable(label) {
    if (label === "Reset Shift" ||
        label === "Toggle Maximize Panel" ||
        label === "Toggle Main Window's Full Screen Mode")
      return false
    return true
  }

  function toggleViewCheck(label) {
    const next = Object.assign({}, root.viewChecks)
    next[label] = !next[label]
    root.viewChecks = next
  }

  property bool gridMenuOpen: false
  property bool optRuleOfThirds: true
  property bool optGoldenRatio: false
  property bool optFieldGuide: false
  property bool optSceneOverlay: true

  property int stripRevision: 0

  property var frameHolds: [1, 1, 1, 1]
  property var navTags: ({})
  property bool loopEnabled: true
  property int loopStart: 0
  property int loopEnd: -1
  property int holdTick: 0
  property int playDir: 1

  property color secondaryColor: "#D95D39"
  property real brushAlpha: 1.0
  property real mixR: 0.12
  property real mixG: 0.11
  property real mixB: 0.14
  property var paletteColors: [
    "#000000", "#FFFDF7", "#D95D39", "#3B7A57",
    "#2E5EAA", "#F2C14E", "#8E5572", "#6C757D"
  ]

  function runTopMenuAction(menuName, act) {
    try {
      // Scene & Camera dialogs
      if (act === "Camera Settings...") {
        root.sceneSettingsOpen = false
        root.cameraSettingsOpen = true
      } else if (act === "Scene Settings..." || act === "Level Settings..." ||
                 act === "Canvas Size..." || act === "Preview Settings..." ||
                 act === "Output Settings..." || act === "Cleanup Settings...") {
        root.cameraSettingsOpen = false
        root.sceneSettingsOpen = true
      } else if (act === "Insert Frame" || act === "Create Blank Drawing" || act === "Add Frames...") {
        appStudio.insertBlankFrame(false)
      } else if (act === "Remove Frame" || act === "Remove Empty Columns" || act === "Remove All Unused Levels") {
        appStudio.removeCurrentFrame()
      } else if (act === "Duplicate Drawing" || act === "Clone Cells" || act === "Clone Sub-Scene" || act === "Repeat...") {
        appStudio.copyCurrentFrame()
        appStudio.pasteFrame(true, false)
      } else if (act === "Merge" || act === "Merge Levels" || act === "Merge Tlv Levels..." || act === "Collapse") {
        appStudio.pasteFrame(false, false)
      } else if (act === "Delete Match Lines" || act === "Clear Frames") {
        appStudio.clearCurrentFrame()
      } else if (act === "Load Level..." || act === "Replace Level..." || act === "Tracking..." || act === "Apply Lip Sync to Column") {
        appStudio.pickSystemSceneFile()
      } else if (act === "Replace Parent Directory...") {
        appStudio.pickSystemFolder()
      } else if (act === "Save Level" || act === "Save All Levels" || act === "Save Sub-Scene As...") {
        appStudio.saveScene()
      } else if (act === "Save Level As...") {
        root.saveAsModalOpen = true
      } else if (act === "Export Level" || act === "Render" || act === "Save Previewed Frames" || act === "Fast Render to MP4") {
        appStudio.exportFormat("sequence", root.frameHolds)
      } else if (act === "Save and Render") {
        appStudio.saveScene()
        appStudio.exportFormat("sequence", root.frameHolds)
      } else if (act === "Reload" || act === "Revert to Cleaned Up") {
        if (appStudio.scenePath && appStudio.scenePath.length > 0)
          appStudio.loadScene(appStudio.scenePath)
      } else if (act === "Brightness and Contrast..." || act === "Adjust Levels..." ||
                 act === "Adjust Thickness..." || act === "Antialias..." ||
                 act === "Binarize..." || act === "Color Fade..." ||
                 act === "Remove Vector Overflow" || act === "Replace Vectors with Simplified Vectors" ||
                 act === "Convert to Vectors..." || act === "Vectors to Smart Raster" ||
                 act === "Cleanup" || act === "Apply Match Lines...") {
        appStudio.applyFrameEffect(act)
      } else if (act === "Reverse" || act === "Swing" || act === "Random" ||
                 act === "Roll Up" || act === "Roll Down") {
        appStudio.reorderFrames(act)
      } else if (act === "Autoexpose" || act === "Autorenumber" || act === "Fill In Empty Cells" || act === "Resequence") {
        const list = []
        for (let i = 0; i < appStudio.frameCount; ++i)
          list.push(Math.max(1, root.holdFor(i)))
        root.frameHolds = list
      } else if (act === "Time Stretch..." || act === "Insert Multiple Keys" || act === "Set Multiple Stop Frames") {
        root.setHoldFor(appStudio.currentFrame, Math.max(2, root.holdFor(appStudio.currentFrame) * 2))
      } else if (act === "Remove Multiple Keys" || act === "Remove Multiple Stop Frames") {
        root.setHoldFor(appStudio.currentFrame, 1)
      } else if (act === "Stop Frame Hold") {
        root.setHoldFor(appStudio.currentFrame, Math.max(1, appStudio.fps))
      } else if (act === "Loop Frames") {
        root.loopStart = 0
        root.loopEnd = Math.max(0, appStudio.frameCount - 1)
        root.loopEnabled = true
      } else if (act === "Remove Frame Loop") {
        root.loopEnabled = false
      } else if (act === "Play" || act === "Preview" || act === "Preview Cleanup" || act === "Camera Test" || act === "Inbetween Flip") {
        if (!appStudio.playing) {
          root.holdTick = 0
          root.playDir = 1
          appStudio.togglePlay()
        }
      } else if (act === "Pause") {
        if (appStudio.playing)
          appStudio.togglePlay()
      } else if (act === "Loop" || act === "Link Flipbooks") {
        root.loopEnabled = !root.loopEnabled
      } else if (act === "Ping Pong") {
        root.pingPong = !root.pingPong
        root.playDir = 1
      } else if (act === "First Frame") {
        appStudio.currentFrame = 0
      } else if (act === "Last Frame") {
        appStudio.currentFrame = Math.max(0, appStudio.frameCount - 1)
      } else if (act === "Previous Frame" || act === "Previous Step" || act === "Previous Drawing" || act === "Previous Key") {
        appStudio.currentFrame = Math.max(0, appStudio.currentFrame - 1)
      } else if (act === "Next Frame" || act === "Next Step" || act === "Next Drawing" || act === "Next Key") {
        appStudio.currentFrame = Math.min(Math.max(0, appStudio.frameCount - 1), appStudio.currentFrame + 1)
      } else if (act === "Symmetry Guide") {
        appStudio.symmetryEnabled = !appStudio.symmetryEnabled
      } else if (act === "Perspective Grids") {
        appStudio.perspectiveGrid = !appStudio.perspectiveGrid
      } else if (act === "Safe Area") {
        root.safeAreaVisible = !root.safeAreaVisible
      } else if (act === "Grids and Overlays") {
        root.gridVisible = !root.gridVisible
      } else if (act === "Guide") {
        root.optSceneOverlay = !root.optSceneOverlay
      } else if (menuName === "view" && root.isViewItemCheckable(act)) {
        root.toggleViewCheck(act)
      } else if (act === "Reset Shift") {
        root.viewerPanX = 0.0
        root.viewerPanY = 0.0
        root.viewerZoom = 1.0
        root.viewerAngle = 0.0
      } else if (act === "Toggle Maximize Panel" || act === "Toggle Main Window's Full Screen Mode") {
        root.stripOpen = !root.stripOpen
        root.drawerOpen = !root.drawerOpen
      } else if (act === "Style Editor" || act === "Palette" || act === "Studio Palette" || act === "Color Model") {
        root.paletteOpen = !root.paletteOpen
      } else if (act === "Display in Level Strip" || act === "Level Strip" || act === "Scene Cast") {
        root.stripOpen = !root.stripOpen
      } else if (act === "Xsheet" || act === "Timeline") {
        root.drawerOpen = !root.drawerOpen
      } else if (act === "Function Editor") {
        root.activeRoom = "Timing"
      } else if (act === "Schematic" || act === "FX Browser" || act === "FX Editor") {
        root.activeRoom = "FX"
      } else if (act === "File Browser" || act === "Locator") {
        root.activeRoom = "Browser"
      } else if (act === "History" || act === "Message Center" || act === "Tasks") {
        root.activeRoom = "History"
      } else if (act === "Stop Motion Controls" || act === "Motion Paths" || act === "Record Audio") {
        root.activeRoom = "StopMotion"
        if (act === "Motion Paths")
          root.stopMotionTab = 5
      } else if (act === "Startup Popup...") {
        root.startupOpen = true
      } else if (act === "Viewer" || act === "ComboViewer" || act === "Flipbook" || act === "Expose in Scene") {
        root.activeRoom = "2D"
      } else if (act === "Online Manual...") {
        Qt.openUrlExternally("https://readthedocs.io")
      } else if (act === "What's New...") {
        Qt.openUrlExternally("https://tahoma2d.org")
      } else if (act === "Community Forum...") {
        Qt.openUrlExternally("https://tahoma2d.org")
      } else if (act === "Report a Bug...") {
        Qt.openUrlExternally("https://github.com")
      // Edit -> Group & Arrange sub-indexes
      } else if (act === "Group" || act === "Ungroup" || act === "Enter Group" || act === "Exit Group") {
        appStudio.activeTool = "selection"
        root.stripRevision += 1
      } else if (act === "Move to Front" || act === "Move Forward One") {
        appStudio.reorderFrames("Roll Up")
      } else if (act === "Move Back One" || act === "Move to Back") {
        appStudio.reorderFrames("Roll Down")
      // Level -> New sub-indexes
      } else if (act === "New Folder") {
        appStudio.pickSystemFolder()
      } else if (act === "New Level..." || act === "New Raster Level" ||
                 act === "New Smart Raster Level" || act === "New Vector Level" ||
                 act === "New Note Level") {
        root.nextLevelName()
        appStudio.insertBlankFrame(false)
      // Cells -> Reframe, Step, Each, Drawing Substitution, Inbetween sub-indexes
      } else if (act === "Reframe on 1's" || act === "Reset Step") {
        root.setHoldFor(appStudio.currentFrame, 1)
      } else if (act === "Reframe on 2's" || act === "Step 2" || act === "Each 2") {
        root.setHoldFor(appStudio.currentFrame, 2)
      } else if (act === "Reframe on 3's" || act === "Step 3" || act === "Each 3") {
        root.setHoldFor(appStudio.currentFrame, 3)
      } else if (act === "Reframe on 4's" || act === "Step 4" || act === "Each 4") {
        root.setHoldFor(appStudio.currentFrame, 4)
      } else if (act === "Reframe with Empty Inbetweens...") {
        root.setHoldFor(appStudio.currentFrame, 2)
        appStudio.insertBlankFrame(false)
      } else if (act === "Increase Step") {
        root.setHoldFor(appStudio.currentFrame, root.holdFor(appStudio.currentFrame) + 1)
      } else if (act === "Decrease Step") {
        root.setHoldFor(appStudio.currentFrame, Math.max(1, root.holdFor(appStudio.currentFrame) - 1))
      } else if (act === "Drawing Substitution Forward" || act === "Similar Drawing Substitution Forward") {
        appStudio.currentFrame = (appStudio.currentFrame + 1) % Math.max(1, appStudio.frameCount)
      } else if (act === "Drawing Substitution Backward" || act === "Similar Drawing Substitution Backward") {
        const totalF = Math.max(1, appStudio.frameCount)
        appStudio.currentFrame = (appStudio.currentFrame - 1 + totalF) % totalF
      } else if (act === "Linear" || act === "Ease In" || act === "Ease Out" || act === "Ease In/Out") {
        appStudio.copyCurrentFrame()
        appStudio.pasteFrame(true, false)
        appStudio.applyFrameEffect("Color Fade...")
      // Panels -> Custom Panels & Help -> Troubleshoot sub-indexes
      } else if (act === "Export") {
        appStudio.exportFormat("scene", root.frameHolds)
      } else if (act === "Reset All Default Rooms") {
        root.activeRoom = "2D"
        root.stripOpen = true
        root.drawerOpen = true
        root.viewerZoom = 1.0
        root.viewerPanX = 0.0
        root.viewerPanY = 0.0
        root.viewerAngle = 0.0
      } else if (act === "Open Log Folder") {
        appStudio.pickSystemFolder()
      } else if (act === "Reset Preferences") {
        appStudio.brushSize = 8.27
        appStudio.brushHardness = 100
        appStudio.brushSmooth = 0
        appStudio.brushOpacityMax = 100
        root.viewerZoom = 1.0
        root.viewerPanX = 0.0
        root.viewerPanY = 0.0
        root.viewerAngle = 0.0
      // Edit actions (Undo..Invert Selection)
      } else if (act === "Undo") {
        appStudio.undo()
      } else if (act === "Redo") {
        appStudio.redo()
      } else if (act === "Cut") {
        appStudio.cutCurrentFrame()
      } else if (act === "Copy") {
        appStudio.copyCurrentFrame()
      } else if (act === "Paste Insert" || act === "Paste as a Copy") {
        appStudio.pasteFrame(true, false)
      } else if (act === "Paste Insert Below/Before") {
        appStudio.pasteFrame(true, true)
      } else if (act === "Paste Into") {
        appStudio.pasteFrame(false, false)
      } else if (act === "Insert") {
        appStudio.insertBlankFrame(false)
      } else if (act === "Insert Below/Before") {
        appStudio.insertBlankFrame(true)
      } else if (act === "Delete") {
        appStudio.clearCurrentFrame()
      } else if (act === "Remove Cells") {
        appStudio.removeCurrentFrame()
      } else if (act === "Select All" || act === "Invert Selection" ||
                 act === "Guided Tweening Controls" || act === "Align and Distribute Panel" ||
                 act === "Vector Guided Tweening") {
        appStudio.activeTool = "selection"
      } else if (act === "Command Bar" || act === "Toolbar" || act === "Tool Option Bar" ||
                 act === "Preproduction Board" || act === "Batch Servers") {
        root.stripOpen = !root.stripOpen
      } else if (act === "Tips...") {
        root.statusBanner = "Tip: 1 finger draws or drags PNG/text; 2 fingers pinch-zoom"
      } else if (act === "About Tahoma2D...") {
        root.statusBanner = "Tahoma2D Mobile (BSD-3-Clause)"
      } else if (act === "Open Sub-Scene" || act === "Close Sub-Scene" ||
                 act === "Explode Sub-Scene" || act === "Toggle Edit In Place") {
        root.activeRoom = (root.activeRoom === "FX") ? "2D" : "FX"
        root.stripRevision += 1
      } else if (act === "New Output") {
        appStudio.exportFormat("sequence", root.frameHolds)
      } else if (act === "Convert to use Implicit Holds" || act === "Convert to use Explicit Holds") {
        const synced = []
        for (let i = 0; i < appStudio.frameCount; ++i)
          synced.push(act.indexOf("Implicit") !== -1 ? 1 : Math.max(2, root.holdFor(i)))
        root.frameHolds = synced
      } else if (act === "Renumber...") {
        root.levelNameIndex = 0
        root.smLevelName = root.currentLevelName()
      } else if (act === "Info...") {
        root.statusBanner = "Level " + root.currentLevelName() + " | " + appStudio.frameCount + " frames | " + appStudio.fps + " fps"
      } else if (act === "Auto Input Cell Number...") {
        root.setHoldFor(appStudio.currentFrame, 1)
        root.stripRevision += 1
      } else if (act === "Cleanup Settings") {
        root.cameraSettingsOpen = false
        root.sceneSettingsOpen = true
      } else if (act === "Open Reports Folder...") {
        appStudio.pickSystemFolder()
      }
      root.statusBanner = act
      root.stripRevision += 1
    } catch (err) {
      root.statusBanner = act
    }
  }

  function holdFor(idx) {
    return (idx >= 0 && idx < root.frameHolds.length) ? root.frameHolds[idx] : 1
  }

  function setHoldFor(idx, val) {
    const next = root.frameHolds.slice()
    while (next.length < appStudio.frameCount)
      next.push(1)
    next[idx] = Math.max(1, Math.min(600, val))
    root.frameHolds = next
  }

  function holdSeconds(frames) {
    return (frames / Math.max(1, appStudio.fps)).toFixed(2) + "s"
  }

  function effectiveLoopEnd() {
    const maxIdx = Math.max(0, appStudio.frameCount - 1)
    if (root.loopEnd < 0 || root.loopEnd > maxIdx)
      return maxIdx
    return Math.max(root.loopStart, root.loopEnd)
  }

  function toggleTag(idx) {
    const copy = Object.assign({}, root.navTags)
    copy[idx] = !copy[idx]
    root.navTags = copy
  }

  function pad4(n) {
    const s = String(n)
    return "0000".slice(s.length) + s
  }

  Timer {
    id: autoSaveTimer
    running: root.autoSaveEnabled && !root.startupOpen
    repeat: true
    interval: Math.max(1, root.autoSaveMinutes) * 60000
    onTriggered: appStudio.saveScene()
  }

  Timer {
    id: timingPlayer
    interval: 16
    repeat: true
    running: appStudio.playing
    onRunningChanged: {
      root.playAccumMs = 0.0
      root.lastPlayTickMs = Date.now()
    }
    onTriggered: {
      const now = Date.now()
      const dt = (root.lastPlayTickMs > 0) ? Math.min(100, Math.max(0, now - root.lastPlayTickMs)) : 16
      root.lastPlayTickMs = now
      const frameMs = 1000.0 / Math.max(1, Math.min(120, appStudio.fps))
      root.playAccumMs += dt
      if (root.playAccumMs < frameMs)
        return
      while (root.playAccumMs >= frameMs) {
        root.playAccumMs -= frameMs
        const needHolds = root.holdFor(appStudio.currentFrame)
        if (root.holdTick + 1 < needHolds) {
          root.holdTick += 1
          continue
        }
        root.holdTick = 0
        const maxFrame = Math.max(0, appStudio.frameCount - 1)
        const startIdx = Math.max(0, Math.min(root.loopStart, maxFrame))
        const endIdx = Math.max(startIdx, Math.min(root.effectiveLoopEnd(), maxFrame))
        if (startIdx === endIdx) {
          appStudio.currentFrame = startIdx
          continue
        }
        if (root.pingPong) {
          let next = appStudio.currentFrame + root.playDir
          if (next >= endIdx) {
            next = endIdx
            root.playDir = -1
          } else if (next <= startIdx) {
            next = startIdx
            root.playDir = 1
            if (!root.loopEnabled)
              appStudio.togglePlay()
          }
          appStudio.currentFrame = next
        } else if (root.loopEnabled) {
          root.playDir = 1
          appStudio.currentFrame = (appStudio.currentFrame < startIdx || appStudio.currentFrame >= endIdx)
              ? startIdx : (appStudio.currentFrame + 1)
        } else if (appStudio.currentFrame < maxFrame) {
          root.playDir = 1
          appStudio.currentFrame += 1
        } else {
          appStudio.togglePlay()
          break
        }
      }
    }
  }

  component StudioBtn: Button {
    property bool active: false
    implicitWidth: Math.max(44, labelItem.implicitWidth + leftPadding + rightPadding)
    height: 34
    leftPadding: 10
    rightPadding: 10
    font.pixelSize: 12
    font.bold: true
    contentItem: Text {
      id: labelItem
      text: parent.text
      font: parent.font
      color: parent.active ? "#FFFFFF" : "#DCDCDC"
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
      radius: 4
      color: parent.active ? "#4E7FB8" : (parent.down ? "#555555" : "#404040")
      border.color: parent.active ? "#8AB4E8" : "#5A5A5A"
      border.width: 1
    }
  }

  Component.onCompleted: {
    const lastP = appStudio.lastSavedScene()
    if (lastP && lastP.length > 0) {
      appStudio.loadScene(lastP)
      root.stripRevision += 1
      root.statusBanner = "Restored: " + lastP.split("/").pop()
    }

    appStudio.brushColor = "#1E1B24"
    appStudio.brushSize = 8.27
    appStudio.requestRuntimePermissions()
  }

  // Top menu bar, room tabs (2D..History), and viewer info header
  Rectangle {
    id: topRoomBar
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: root.isLandscape ? 54 : 82
    color: "#242424"
    border.color: "#181818"
    border.width: 1
    z: 16

    // Row 1: File..Help menu strip + 2D / StopMotion / Timing / FX / Browser / History rooms
    Flickable {
      x: 4
      y: 2
      width: parent.width - 8
      height: 26
      contentWidth: menuRoomRow.implicitWidth
      contentHeight: 26
      flickableDirection: Flickable.HorizontalFlick
      clip: true

      Row {
        id: menuRoomRow
        spacing: 4

        Repeater {
          model: ["File", "Edit", "Scene", "Level", "Cells", "Play", "Render", "Cleanup", "View", "Panels", "Help"]
          delegate: StudioBtn {
            height: 24
            leftPadding: 7
            rightPadding: 7
            text: modelData
            TapHandler {
              gesturePolicy: TapHandler.WithinBounds
              onTapped: {
                const k = modelData.toLowerCase()
                const mapped = parent.mapToItem(root.contentItem, 0, 0)
                root.openMenuAnchorX = Math.max(4, mapped.x)
                root.openMenuAnchorRight = Math.min(root.width - 4, mapped.x + parent.width)
                root.pressedMenuKey = ""
                root.openSubmenu = ""
                root.openMenu = (root.openMenu === k) ? "" : k
              }
            }
          }
        }

        Rectangle { width: 1; height: 20; y: 2; color: "#4D4D4D" }

        Repeater {
          model: ["2D", "StopMotion", "Timing", "FX", "Browser", "History"]
          delegate: Button {
            height: 24
            leftPadding: 8
            rightPadding: 8
            font.pixelSize: 11
            font.bold: true
            text: modelData
            contentItem: Text {
              text: parent.text
              font: parent.font
              color: root.activeRoom === modelData ? "#FFFFFF" : "#D0D0D0"
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
              radius: 2
              color: root.activeRoom === modelData ? "#B85BA4" : "#363636"
              border.color: root.activeRoom === modelData ? "#C47AB7" : "#4E4E4E"
              border.width: 1
            }
            onClicked: {
              root.activeRoom = modelData
              if (modelData === "Timing")
                root.drawerOpen = true
              else if (modelData === "Timing")
                root.drawerOpen = true
            }
          }
        }

        StudioBtn {
          height: 24
          leftPadding: 7
          rightPadding: 7
          active: root.layoutLocked
          text: root.layoutLocked ? "Locked" : "Unlock"
          onClicked: root.layoutLocked = !root.layoutLocked
        }
        StudioBtn {
          height: 24
          leftPadding: 7
          rightPadding: 7
          text: "Reset Position"
          onClicked: {
            root.viewerZoom = 1.0
            root.viewerPanX = 0.0
            root.viewerPanY = 0.0
            root.viewerAngle = 0.0
            root.flipH = false
            root.flipV = false
          }
        }
      }
    }

    // Row 2: Project shortcuts (Startup, Open Project..., Open .tnz..., Save, Level Strip)
    Flickable {
      visible: !root.isLandscape
      x: 4
      y: 30
      width: parent.width - 8
      height: 24
      contentWidth: roomRow.implicitWidth
      contentHeight: 24
      flickableDirection: Flickable.HorizontalFlick
      clip: true

      Row {
        id: roomRow
        spacing: 4
        StudioBtn {
          height: 24
          active: root.startupOpen
          text: "Startup"
          onClicked: root.startupOpen = !root.startupOpen
        }
        StudioBtn {
          height: 24
          text: "Open Project..."
          onClicked: appStudio.pickSystemFolder()
        }
        StudioBtn {
          height: 24
          text: "Open .tnz..."
          onClicked: appStudio.pickSystemSceneFile()
        }
        StudioBtn {
          height: 24
          text: "Save"
          onClicked: appStudio.saveScene()
        }
        StudioBtn {
          height: 24
          active: root.stripOpen
          text: "Level Strip"
          onClicked: root.stripOpen = !root.stripOpen
        }
      }
    }

    // Row 3: Viewer title strip ("Scene: ... :: Frame: ... :: Level: J.1 :: Zoom: 100%") + viewer toggles
    Rectangle {
      x: 0
      y: root.isLandscape ? 28 : 56
      width: parent.width
      height: 26
      color: "#2E2E2E"
      border.color: "#1B1B1B"
      border.width: 1

      Flickable {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        contentWidth: viewerHdrRow.implicitWidth
        contentHeight: 26
        flickableDirection: Flickable.HorizontalFlick
        clip: true

        Row {
          id: viewerHdrRow
          spacing: 6
          height: 26

          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: "#DCDCDC"
            font.pixelSize: 11
            text: "Scene: " + root.currentSceneName() +
                  "  ::  Frame: " + (appStudio.currentFrame + 1) +
                  "  ::  Level: " + root.currentLevelName() + "." + (appStudio.currentFrame + 1) +
                  "  ::  Zoom: " + Math.round(root.viewerZoom * 100) + "%"
          }
          Text { anchors.verticalCenter: parent.verticalCenter; color: "#D0D0D0"; font.pixelSize: 11; text: "Size Min:" }
          TextField {
            width: 34; height: 20; padding: 2; color: "#FFFFFF"; font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter; inputMethodHints: Qt.ImhFormattedNumbersOnly
            text: String(root.brushSizeMin)
            onEditingFinished: {
              const v = parseFloat(text)
              if (!isNaN(v) && v >= 0) root.brushSizeMin = Math.min(v, appStudio.brushSize)
            }
            background: Rectangle { radius: 2; color: "#1F1F1F"; border.color: "#555555"; border.width: 1 }
          }
          Slider {
            width: 56; height: 20; from: 0.5; to: 40; value: appStudio.brushSize
            onMoved: appStudio.brushSize = +value.toFixed(2)
          }
          Text { anchors.verticalCenter: parent.verticalCenter; color: "#D0D0D0"; font.pixelSize: 11; text: "Max:" }
          TextField {
            width: 42; height: 20; padding: 2; color: "#FFFFFF"; font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter; inputMethodHints: Qt.ImhFormattedNumbersOnly
            text: appStudio.brushSize.toFixed(2).replace(/\.00$/, "")
            onEditingFinished: {
              const v = parseFloat(text)
              if (!isNaN(v) && v >= 0.5) appStudio.brushSize = Math.max(0.5, Math.min(120, v))
            }
            background: Rectangle { radius: 2; color: "#1F1F1F"; border.color: "#555555"; border.width: 1 }
          }
          Text { anchors.verticalCenter: parent.verticalCenter; color: "#D0D0D0"; font.pixelSize: 11; text: "Hardness:" }
          TextField {
            width: 36; height: 20; padding: 2; color: "#FFFFFF"; font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter; inputMethodHints: Qt.ImhDigitsOnly
            text: String(Math.round(appStudio.brushHardness))
            onEditingFinished: {
              const v = parseFloat(text)
              if (!isNaN(v)) appStudio.brushHardness = Math.max(0, Math.min(100, v))
            }
            background: Rectangle { radius: 2; color: "#1F1F1F"; border.color: "#555555"; border.width: 1 }
          }
          Slider {
            width: 52; height: 20; from: 0; to: 100; value: appStudio.brushHardness
            onMoved: appStudio.brushHardness = Math.round(value)
          }
          Text { anchors.verticalCenter: parent.verticalCenter; color: "#D0D0D0"; font.pixelSize: 11; text: "Smooth:" }
          TextField {
            width: 34; height: 20; padding: 2; color: "#FFFFFF"; font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter; inputMethodHints: Qt.ImhDigitsOnly
            text: String(Math.round(appStudio.brushSmooth))
            onEditingFinished: {
              const v = parseFloat(text)
              if (!isNaN(v)) appStudio.brushSmooth = Math.max(0, Math.min(100, v))
            }
            background: Rectangle { radius: 2; color: "#1F1F1F"; border.color: "#555555"; border.width: 1 }
          }
          Slider {
            width: 52; height: 20; from: 0; to: 100; value: appStudio.brushSmooth
            onMoved: appStudio.brushSmooth = Math.round(value)
          }
          Text { anchors.verticalCenter: parent.verticalCenter; color: "#D0D0D0"; font.pixelSize: 11; text: "Opacity Min:" }
          TextField {
            width: 32; height: 20; padding: 2; color: "#FFFFFF"; font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter; inputMethodHints: Qt.ImhDigitsOnly
            text: String(Math.round(root.brushOpacityMin))
            onEditingFinished: {
              const v = parseFloat(text)
              if (!isNaN(v)) root.brushOpacityMin = Math.max(0, Math.min(100, v))
            }
            background: Rectangle { radius: 2; color: "#1F1F1F"; border.color: "#555555"; border.width: 1 }
          }
          Slider {
            width: 52; height: 20; from: 0; to: 100; value: appStudio.brushOpacityMax
            onMoved: appStudio.brushOpacityMax = Math.round(value)
          }
          Text { anchors.verticalCenter: parent.verticalCenter; color: "#D0D0D0"; font.pixelSize: 11; text: "Max:" }
          TextField {
            width: 36; height: 20; padding: 2; color: "#FFFFFF"; font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter; inputMethodHints: Qt.ImhDigitsOnly
            text: String(Math.round(appStudio.brushOpacityMax))
            onEditingFinished: {
              const v = parseFloat(text)
              if (!isNaN(v)) appStudio.brushOpacityMax = Math.max(0, Math.min(100, v))
            }
            background: Rectangle { radius: 2; color: "#1F1F1F"; border.color: "#555555"; border.width: 1 }
          }
          StudioBtn {
            height: 20; leftPadding: 6; rightPadding: 6
            active: appStudio.paintBehind
            text: "Paint Behind"
            onClicked: appStudio.paintBehind = !appStudio.paintBehind
          }
          StudioBtn {
            height: 20; leftPadding: 6; rightPadding: 6
            active: appStudio.lockAlpha
            text: "Lock Alpha"
            onClicked: appStudio.lockAlpha = !appStudio.lockAlpha
          }
          StudioBtn {
            height: 20; leftPadding: 6; rightPadding: 6
            active: root.gridVisible
            text: "Grid"
            onClicked: root.gridVisible = !root.gridVisible
          }
          Text { anchors.verticalCenter: parent.verticalCenter; color: "#D0D0D0"; font.pixelSize: 11; text: "Preset:" }
          StudioBtn {
            height: 20; leftPadding: 6; rightPadding: 6
            text: root.brushPresets[root.activePresetIdx].name + " ▾"
            onClicked: {
              root.activePresetIdx = (root.activePresetIdx + 1) % root.brushPresets.length
              const pr = root.brushPresets[root.activePresetIdx]
              root.brushSizeMin = pr.min
              appStudio.brushSize = pr.max
              appStudio.brushHardness = pr.hard
              appStudio.brushSmooth = pr.smooth
              root.brushOpacityMin = pr.opMin
              appStudio.brushOpacityMax = pr.opMax
            }
          }
          StudioBtn {
            height: 20; implicitWidth: 20; leftPadding: 2; rightPadding: 2
            text: "+"
            onClicked: {
              const next = root.brushPresets.slice()
              next.push({
                name: "Preset " + next.length,
                min: root.brushSizeMin,
                max: appStudio.brushSize,
                hard: appStudio.brushHardness,
                smooth: appStudio.brushSmooth,
                opMin: root.brushOpacityMin,
                opMax: appStudio.brushOpacityMax
              })
              root.brushPresets = next
              root.activePresetIdx = next.length - 1
            }
          }
          StudioBtn {
            height: 20; implicitWidth: 20; leftPadding: 2; rightPadding: 2
            text: "-"
            onClicked: {
              if (root.activePresetIdx > 0 && root.brushPresets.length > 1) {
                const next = root.brushPresets.slice()
                next.splice(root.activePresetIdx, 1)
                root.brushPresets = next
                root.activePresetIdx = Math.max(0, root.activePresetIdx - 1)
              }
            }
          }
          // 1. Symmetry icon (opposing triangles across dashed axis)
          Rectangle {
            width: 24; height: 22; radius: 2
            color: appStudio.symmetryEnabled ? "#B85BA4" : "#3C3C3C"
            border.color: appStudio.symmetryEnabled ? "#C47AB7" : "#525252"
            border.width: 1
            Image {
              anchors.centerIn: parent
              width: 16; height: 16
              source: "data:image/svg+xml;utf8,<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='none' stroke='%23E6E6E6' stroke-width='1.8'><path d='M12 3v3M12 10v4M12 18v3'/><polygon points='4,7 9,12 4,17'/><polygon points='20,7 15,12 20,17'/></svg>"
            }
            MouseArea {
              anchors.fill: parent
              onClicked: appStudio.symmetryEnabled = !appStudio.symmetryEnabled
            }
          }
          // 2. Perspective Grid icon
          Rectangle {
            width: 24; height: 22; radius: 2
            color: appStudio.perspectiveGrid ? "#B85BA4" : "#3C3C3C"
            border.color: appStudio.perspectiveGrid ? "#C47AB7" : "#525252"
            border.width: 1
            Image {
              anchors.centerIn: parent
              width: 16; height: 16
              source: "data:image/svg+xml;utf8,<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='none' stroke='%23E6E6E6' stroke-width='1.5'><polygon points='3,5 21,11 21,19 3,19'/><path d='M3,12 L21,15 M9,7 L9,19 M15,9 L15,19'/></svg>"
            }
            MouseArea {
              anchors.fill: parent
              onClicked: appStudio.perspectiveGrid = !appStudio.perspectiveGrid
            }
          }
          // 3. Safe Area icon (nested rectangles)
          Rectangle {
            width: 24; height: 22; radius: 2
            color: root.safeAreaVisible ? "#B85BA4" : "#3C3C3C"
            border.color: root.safeAreaVisible ? "#C47AB7" : "#525252"
            border.width: 1
            Image {
              anchors.centerIn: parent
              width: 16; height: 16
              source: "data:image/svg+xml;utf8,<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='none' stroke='%23E6E6E6' stroke-width='1.8'><rect x='3' y='5' width='18' height='14'/><rect x='7' y='8.5' width='10' height='7'/></svg>"
            }
            MouseArea {
              anchors.fill: parent
              onClicked: root.safeAreaVisible = !root.safeAreaVisible
            }
          }
          // 4. Grid toggle + dropdown arrow (Rule of Thirds, Golden Ratio, Field Guide, Scene Overlay)
          Row {
            spacing: 1
            Rectangle {
              width: 22; height: 22; radius: 2
              color: root.gridVisible ? "#B85BA4" : "#3C3C3C"
              border.color: root.gridVisible ? "#C47AB7" : "#525252"
              border.width: 1
              Image {
                anchors.centerIn: parent
                width: 15; height: 15
                source: "data:image/svg+xml;utf8,<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='none' stroke='%23E6E6E6' stroke-width='1.8'><rect x='4' y='4' width='16' height='16'/><path d='M9.3 4v16M14.6 4v16M4 9.3h16M4 14.6h16'/></svg>"
              }
              MouseArea {
                anchors.fill: parent
                onClicked: root.gridVisible = !root.gridVisible
              }
            }
            Rectangle {
              width: 14; height: 22; radius: 2
              color: root.gridMenuOpen ? "#B85BA4" : "#3C3C3C"
              border.color: "#525252"
              border.width: 1
              Text {
                anchors.centerIn: parent
                text: "▾"
                color: "#E6E6E6"
                font.pixelSize: 11
              }
              MouseArea {
                anchors.fill: parent
                onClicked: root.gridMenuOpen = !root.gridMenuOpen
              }
            }
          }
          StudioBtn {
            height: 22
            leftPadding: 6
            rightPadding: 6
            active: appStudio.onionSkin
            text: "Onion"
            onClicked: appStudio.onionSkin = !appStudio.onionSkin
          }
        }
      }
    }
  }

  // Room-specific side/overlay panels (StopMotion, Timing, FX, Browser, History)
  Rectangle {
    id: activeRoomPanel
    visible: root.activeRoom !== "2D"
    readonly property bool dockRightStopMotion: root.isLandscape && root.activeRoom === "StopMotion"
    readonly property bool splitLeftFx: root.isLandscape && root.activeRoom === "FX"
    readonly property bool splitRightTiming: root.isLandscape && root.activeRoom === "Timing"
    readonly property bool fullRoom: (!splitLeftFx && root.activeRoom === "FX") || root.activeRoom === "Browser" || root.activeRoom === "History"
    x: dockRightStopMotion
       ? (parent.width - width)
       : ((root.isLandscape && toolDock.visible) ? toolDock.width : 0)
    y: topRoomBar.height
    width: dockRightStopMotion
           ? Math.min(310, Math.round(parent.width * 0.36))
           : ((splitLeftFx || splitRightTiming)
              ? Math.round((parent.width - (toolDock.visible ? toolDock.width : 0)) * 0.5)
              : (parent.width - x))
    height: (dockRightStopMotion || fullRoom || splitLeftFx || splitRightTiming)
            ? Math.max(120, ((splitLeftFx || splitRightTiming) ? flipbookDrawer.y : playbackBar.y) - topRoomBar.height)
            : Math.min(268, Math.max(185, Math.round((playbackBar.y - topRoomBar.height) * 0.58)))
    color: "#2F2F2F"
    border.color: "#1A1A1A"
    border.width: 1
    z: 18
    clip: true

    // 1. StopMotion Room (Controls | Settings | Options | Light | Tests | Paths)
    Item {
      visible: root.activeRoom === "StopMotion"
      anchors.fill: parent
      anchors.margins: 8

      Flickable {
        id: smTabFlick
        width: parent.width
        height: 28
        contentWidth: smTabRow.implicitWidth
        contentHeight: 28
        flickableDirection: Flickable.HorizontalFlick
        clip: true
        Row {
          id: smTabRow
          spacing: 4
          Repeater {
            model: ["Controls", "Settings", "Options", "Light", "Tests", "Paths"]
            delegate: StudioBtn {
              height: 26
              active: root.stopMotionTab === index
              text: modelData
              onClicked: root.stopMotionTab = index
            }
          }
        }
      }

      Flickable {
        anchors.top: smTabFlick.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: smFooter.top
        anchors.bottomMargin: 6
        contentHeight: smBody.implicitHeight
        clip: true

        Column {
          id: smBody
          width: parent.width
          spacing: 8

          Column {
            visible: root.stopMotionTab === 0
            width: parent.width
            spacing: 7

            Row {
              spacing: 6
              Text { text: "Camera: Device Camera"; color: "#DCDCDC"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
              StudioBtn { height: 26; text: "Refresh"; onClicked: root.stripRevision += 1 }
            }

            Row {
              spacing: 6
              Text { text: "Name: " + root.smLevelName; color: "#DCDCDC"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
              StudioBtn {
                height: 26
                text: "Next New"
                onClicked: root.nextLevelName()
              }
            }

            Row {
              spacing: 6
              Text { text: "Frame: " + root.pad4(appStudio.currentFrame + 1); color: "#E6E6E6"; font.pixelSize: 12; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
              StudioBtn {
                height: 26
                text: "Last Frame"
                onClicked: appStudio.currentFrame = Math.max(0, appStudio.frameCount - 1)
              }
            }

            StudioBtn {
              height: 26
              text: "Expose as: " + root.stopMotionExpose + "s"
              onClicked: {
                root.stopMotionExpose = (root.stopMotionExpose >= 3 ? 1 : root.stopMotionExpose + 1)
                root.setHoldFor(appStudio.currentFrame, root.stopMotionExpose)
              }
            }
          }

          Text {
            visible: root.stopMotionTab === 1
            width: parent.width
            wrapMode: Text.WordWrap
            color: "#CCCCCC"
            font.pixelSize: 12
            text: root.stopMotionLive
                  ? "Device Camera active (auto-exposure ready)."
                  : "Select a camera to change settings."
          }

          Column {
            visible: root.stopMotionTab === 2
            width: parent.width
            spacing: 6

            Row {
              spacing: 6
              StudioBtn {
                height: 26
                active: root.smTimeLapse
                text: root.smTimeLapse ? "Time Lapse: On" : "Use Time Lapse"
                onClicked: root.smTimeLapse = !root.smTimeLapse
              }
              StudioBtn {
                height: 26
                text: "Interval(sec): " + root.smIntervalSec
                onClicked: root.smIntervalSec = (root.smIntervalSec >= 30 ? 2 : root.smIntervalSec + 2)
              }
            }

            StudioBtn {
              height: 26
              active: root.smNumpad
              text: "Use Numpad Shortcuts When Active"
              onClicked: root.smNumpad = !root.smNumpad
            }

            StudioBtn {
              height: 26
              active: root.smPlaySound
              text: "Play Sound on Capture"
              onClicked: root.smPlaySound = !root.smPlaySound
            }

            StudioBtn {
              height: 26
              text: "Capture Review Time: " + root.smReviewSec + "s"
              onClicked: root.smReviewSec = (root.smReviewSec >= 5 ? 0 : root.smReviewSec + 1)
            }
          }

          Column {
            visible: root.stopMotionTab === 3
            width: parent.width
            spacing: 6

            Row {
              spacing: 6
              StudioBtn {
                height: 26
                active: root.smBlackout
                text: "Blackout all Screens"
                onClicked: root.smBlackout = !root.smBlackout
              }
              StudioBtn {
                height: 26
                active: root.smScreen1
                text: "Screen 1"
                onClicked: root.smScreen1 = !root.smScreen1
              }
            }

            StudioBtn {
              height: 26
              active: root.smOverlayFrame
              text: "Use current frame as overlay."
              onClicked: root.smOverlayFrame = !root.smOverlayFrame
            }

            Row {
              spacing: 8
              Rectangle {
                width: 32
                height: 32
                radius: 3
                color: Qt.rgba(root.smLightR / 255, root.smLightG / 255, root.smLightB / 255, 1.0)
                border.color: "#7A7A7A"
                border.width: 1
              }
              Column {
                spacing: 2
                Text { text: "R: " + root.smLightR + "  G: " + root.smLightG + "  B: " + root.smLightB; color: "#E0E0E0"; font.pixelSize: 11 }
                Row {
                  spacing: 4
                  Slider { width: 58; height: 22; from: 0; to: 255; stepSize: 1; value: root.smLightR; onMoved: root.smLightR = Math.round(value) }
                  Slider { width: 58; height: 22; from: 0; to: 255; stepSize: 1; value: root.smLightG; onMoved: root.smLightG = Math.round(value) }
                  Slider { width: 58; height: 22; from: 0; to: 255; stepSize: 1; value: root.smLightB; onMoved: root.smLightB = Math.round(value) }
                }
              }
            }

            StudioBtn {
              width: parent.width
              height: 28
              text: "Test"
              onClicked: root.smScreen1 = true
            }
          }

          StudioBtn {
            visible: root.stopMotionTab === 4
            width: parent.width
            height: 32
            active: true
            text: "Test Shot"
            onClicked: {
              appStudio.addFrame()
              root.stripRevision += 1
            }
          }

          Column {
            visible: root.stopMotionTab === 5
            width: parent.width
            spacing: 6

            Flickable {
              width: parent.width
              height: 32
              contentWidth: pathToolRow.implicitWidth
              contentHeight: 32
              flickableDirection: Flickable.HorizontalFlick
              clip: true

              Row {
                id: pathToolRow
                spacing: 4
                StudioBtn { height: 30; text: "+ New Path"; onClicked: root.smMotionPathCount += 1 }
                StudioBtn { height: 30; active: appStudio.activeTool === "selection"; text: "Selection"; onClicked: appStudio.activeTool = "selection" }
                StudioBtn { height: 30; active: appStudio.activeTool === "brush"; text: "Brush"; onClicked: appStudio.activeTool = "brush" }
                StudioBtn { height: 30; active: appStudio.activeTool === "controlpoint"; text: "Control Point"; onClicked: appStudio.activeTool = "controlpoint" }
                StudioBtn { height: 30; active: appStudio.activeTool === "pinch"; text: "Pinch"; onClicked: appStudio.activeTool = "pinch" }
                StudioBtn { height: 30; active: appStudio.activeTool === "rect"; text: "Geometric"; onClicked: appStudio.activeTool = "rect" }
              }
            }

            Text {
              text: "Motion Paths: " + root.smMotionPathCount
              color: "#CFCFCF"
              font.pixelSize: 11
            }
          }
        }
      }

      Column {
        id: smFooter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 6

        Row {
          spacing: 8
          Text { text: "Opacity: " + root.stopMotionOpacity; color: "#DCDCDC"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
          Slider {
            width: Math.max(90, smFooter.width - 96)
            height: 24
            from: 0; to: 100; stepSize: 1
            value: root.stopMotionOpacity
            onMoved: root.stopMotionOpacity = Math.round(value)
          }
        }

        Row {
          spacing: 6
          StudioBtn {
            width: (smFooter.width - 6) / 2
            height: 32
            active: true
            text: "Capture"
            onClicked: {
              appStudio.addFrame()
              root.stripRevision += 1
            }
          }
          StudioBtn {
            width: (smFooter.width - 6) / 2
            height: 32
            active: root.stopMotionLive
            text: root.stopMotionLive ? "Stop Live View" : "Start Live View"
            onClicked: root.stopMotionLive = !root.stopMotionLive
          }
        }
      }
    }

    // 2. Timing Room (keeps vertical left tool rail, adds Stage tree + 0..70 frame curve ruler)
    Item {
      visible: root.activeRoom === "Timing"
      anchors.fill: parent
      anchors.margins: 8

      Row {
        anchors.fill: parent
        spacing: 8

        Column {
          width: Math.min(200, parent.width * 0.46)
          height: parent.height
          spacing: 5

          Text { text: "Stage"; color: "#DCDCDC"; font.pixelSize: 12; font.bold: true }
          Text { text: "  Camera1"; color: "#B8B8B8"; font.pixelSize: 11 }
          Text { text: "  Table"; color: "#B8B8B8"; font.pixelSize: 11 }
          Rectangle {
            width: parent.width; height: 22; radius: 2; color: "#4E7FB8"
            Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: root.currentLevelName(); color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
          }
          Text { text: "  FX"; color: "#B8B8B8"; font.pixelSize: 11 }

          Row {
            spacing: 4
            StudioBtn { height: 24; text: "From " + root.fnFrom; onClicked: root.fnFrom = (root.fnFrom >= appStudio.frameCount ? 1 : root.fnFrom + 1) }
            StudioBtn { height: 24; text: "To " + root.fnTo; onClicked: root.fnTo = (root.fnTo >= 70 ? 1 : root.fnTo + 1) }
            StudioBtn { height: 24; text: "Step " + root.fnStep; onClicked: root.fnStep = (root.fnStep >= 4 ? 1 : root.fnStep + 1) }
          }

          Flickable {
            width: parent.width
            height: 26
            contentWidth: interpRow.implicitWidth
            contentHeight: 26
            flickableDirection: Flickable.HorizontalFlick
            clip: true
            Row {
              id: interpRow
              spacing: 4
              Repeater {
                model: ["Constant", "Linear", "Ease In/Out", "Speed In/Out"]
                delegate: StudioBtn {
                  height: 24
                  active: root.fnInterp === modelData
                  text: modelData
                  onClicked: root.fnInterp = modelData
                }
              }
            }
          }

          StudioBtn {
            width: parent.width
            height: 26
            active: true
            text: "Apply"
            onClicked: {
              for (let i = Math.max(0, root.fnFrom - 1); i < Math.min(appStudio.frameCount, root.fnTo); ++i)
                root.setHoldFor(i, root.fnStep)
            }
          }
        }

        // Right Function Editor frame grid (0, 10, 20, 30, 40, 50, 60, 70)
        Rectangle {
          width: parent.width - Math.min(200, parent.width * 0.46) - 8
          height: parent.height
          color: "#262626"
          border.color: "#4A4A4A"
          border.width: 1
          clip: true

          Row {
            anchors.fill: parent
            Repeater {
              model: [0, 10, 20, 30, 40, 50, 60, 70]
              delegate: Rectangle {
                width: Math.max(36, parent.width / 8)
                height: parent.height
                color: "transparent"
                border.color: "#3A3A3A"
                border.width: 1
                Text {
                  x: 3
                  y: 2
                  text: String(modelData)
                  color: "#BDBDBD"
                  font.pixelSize: 10
                }
              }
            }
          }

          Rectangle {
            x: 8 + (appStudio.currentFrame * 4)
            y: 0
            width: 2
            height: parent.height
            color: "#C47AB7"
          }
        }
      }
    }

    // 3. FX Room (left split in landscape, Viewer + Timeline docked on right, 8 SVG toolbar actions)
    Item {
      visible: root.activeRoom === "FX"
      anchors.fill: parent
      anchors.margins: 6

      Column {
        anchors.fill: parent
        spacing: 4

        Rectangle {
          width: parent.width
          height: Math.max(96, parent.height * 0.44)
          color: "#262626"
          border.color: "#4A4A4A"
          border.width: 1
          clip: true

          Row {
            anchors.centerIn: parent
            scale: root.fxZoom
            spacing: root.fxNodesMaximized ? 14 : 10
            Column {
              spacing: 6
              Rectangle {
                width: root.fxNodesMaximized ? 92 : 70
                height: root.fxNodesMaximized ? 44 : 32
                radius: 3
                color: "#4E7FB8"
                border.color: "#8AB4E8"
                border.width: 1
                Text { anchors.centerIn: parent; text: root.currentLevelName() + " / L"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
              }
              Rectangle {
                width: root.fxNodesMaximized ? 92 : 70
                height: root.fxNodesMaximized ? 44 : 32
                radius: 3
                color: "#4E7FB8"
                border.color: "#8AB4E8"
                border.width: 1
                Text { anchors.centerIn: parent; text: root.currentLevelName() + " / " + root.currentLevelName(); color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
              }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "->"; color: "#CCCCCC"; font.bold: true }
            Rectangle {
              width: root.fxNodesMaximized ? 96 : 74
              height: root.fxNodesMaximized ? 44 : 32
              radius: 3
              color: "#3D5A80"
              border.color: "#8AB4E8"
              border.width: 1
              Text { anchors.centerIn: parent; text: "Scene"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "->"; color: "#CCCCCC"; font.bold: true }
            Rectangle {
              width: root.fxNodesMaximized ? 98 : 78
              height: root.fxNodesMaximized ? 44 : 32
              radius: 3
              color: "#B85BA4"
              border.color: "#C47AB7"
              border.width: 1
              Text { anchors.centerIn: parent; text: "Output"; color: "#FFFFFF"; font.pixelSize: 11; font.bold: true }
            }
          }
        }

        Rectangle {
          width: parent.width
          height: 30
          color: "#323232"
          border.color: "#1F1F1F"
          border.width: 1

          Flickable {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            contentWidth: fxBarRow.implicitWidth
            contentHeight: 28
            flickableDirection: Flickable.HorizontalFlick
            clip: true

            Row {
              id: fxBarRow
              spacing: 4
              y: 2

              Repeater {
                model: [
                  { id: "select", svg: "<svg xmlns='http://w3.org' viewBox='0 0 24 24'><path fill='%23E6E6E6' d='M6 3l12 11-5.2 1 3.1 5.4-2.1 1.1-3.1-5.5L6 19z'/></svg>" },
                  { id: "zoom", svg: "<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='none' stroke='%23E6E6E6' stroke-width='2'><circle cx='10.5' cy='10.5' r='6'/><path d='M15.2 15.2L20 20'/></svg>" },
                  { id: "hand", svg: "<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='none' stroke='%23E6E6E6' stroke-width='1.8'><path d='M8 12V6a1.5 1.5 0 013 0v5M11 11V4.5a1.5 1.5 0 013 0V11M14 11V6a1.5 1.5 0 013 0v7.5c0 4-2.2 6.5-5.5 6.5-2.6 0-4.4-1.5-5.8-4.3L4.4 13a1.4 1.4 0 012.3-1.5L8 13'/></svg>" },
                  { id: "fit", svg: "<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='none' stroke='%23E6E6E6' stroke-width='1.8'><rect x='3' y='3' width='18' height='18' rx='1'/><rect x='6' y='12' width='6' height='6' fill='%23B0B0B0'/><path d='M11 13l6-6M13 7h4v4'/></svg>" },
                  { id: "focus", svg: "<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='none' stroke='%23E6E6E6' stroke-width='1.8'><circle cx='12' cy='12' r='6.5'/><path d='M12 2v4M12 18v4M2 12h4M18 12h4M12 9v6M9 12h6'/></svg>" },
                  { id: "reorder", svg: "<svg xmlns='http://w3.org' viewBox='0 0 24 24' fill='%23E6E6E6'><rect x='4' y='5' width='16' height='2.4'/><rect x='4' y='10.8' width='12' height='2.4'/><rect x='4' y='16.6' width='7' height='2.4'/></svg>" },
                  { id: "reset", svg: "<svg xmlns='http://w3.org' viewBox='0 0 28 24'><text x='14' y='16' fill='%23E6E6E6' font-family='sans-serif' font-size='12' font-weight='bold' text-anchor='middle'>1:1</text></svg>" },
                  { id: "maximize", svg: "<svg xmlns='http://w3.org' viewBox='0 0 24 24'><rect x='3' y='5' width='18' height='14' fill='none' stroke='%23E6E6E6' stroke-width='1.8' stroke-dasharray='3,2'/><path fill='%23E6E6E6' d='M12 9l4.5 6h-9z'/></svg>" }
                ]
                delegate: Rectangle {
                  width: 28
                  height: 24
                  radius: 3
                  color: (root.fxMode === modelData.id || (modelData.id === "maximize" && root.fxNodesMaximized))
                         ? "#B85BA4"
                         : "#3C3C3C"
                  border.color: (root.fxMode === modelData.id || (modelData.id === "maximize" && root.fxNodesMaximized))
                                ? "#C47AB7"
                                : "#525252"
                  border.width: 1

                  Image {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: "data:image/svg+xml;utf8," + modelData.svg
                    fillMode: Image.PreserveAspectFit
                  }

                  MouseArea {
                    anchors.fill: parent
                    onClicked: {
                      if (modelData.id === "select" || modelData.id === "zoom" || modelData.id === "hand")
                        root.fxMode = modelData.id
                      else if (modelData.id === "fit")
                        root.fxZoom = 0.85
                      else if (modelData.id === "focus" || modelData.id === "reset")
                        root.fxZoom = 1.0
                      else if (modelData.id === "maximize")
                        root.fxNodesMaximized = !root.fxNodesMaximized
                    }
                  }
                }
              }
            }
          }
        }

        Row {
          width: parent.width
          height: parent.height - Math.max(96, parent.height * 0.44) - 38
          spacing: 6

          Column {
            width: Math.min(185, parent.width * 0.44)
            height: parent.height
            spacing: 4

            TextField {
              id: fxSearchField
              width: parent.width
              height: 26
              placeholderText: "Search:"
              color: "#FFFFFF"
              font.pixelSize: 11
              onTextChanged: root.fxSearch = text.toLowerCase()
              background: Rectangle {
                radius: 2
                color: "#202020"
                border.color: "#4F4F4F"
                border.width: 1
              }
            }

            Flickable {
              width: parent.width
              height: parent.height - 30
              contentHeight: fxListCol.implicitHeight
              clip: true

              Column {
                id: fxListCol
                width: parent.width
                spacing: 3
                Repeater {
                  model: [
                    "Background", "Blur", "Distort", "Gradient",
                    "Image Adjust", "Layer Blending", "Layer Blending (Ino)",
                    "Light", "Matte", "Noise", "Render"
                  ]
                  delegate: Rectangle {
                    visible: root.fxSearch.length === 0 || modelData.toLowerCase().indexOf(root.fxSearch) !== -1
                    width: parent.width
                    height: visible ? 24 : 0
                    radius: 2
                    color: "#383838"
                    border.color: "#4A4A4A"
                    border.width: 1
                    Text {
                      x: 8
                      anchors.verticalCenter: parent.verticalCenter
                      text: modelData
                      color: "#E0E0E0"
                      font.pixelSize: 11
                    }
                  }
                }
              }
            }
          }

          Rectangle {
            width: parent.width - Math.min(185, parent.width * 0.44) - 6
            height: parent.height
            color: "#262626"
            border.color: "#4A4A4A"
            border.width: 1
            Text {
              x: 10
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 8
              text: "+ Swatch Viewer"
              color: "#B8B8B8"
              font.pixelSize: 11
            }
          }
        }
      }
    }

    // 4. Browser Room (no vertical tool rail; full project/directory browser + external file-manager picker)
    Item {
      visible: root.activeRoom === "Browser"
      anchors.fill: parent
      anchors.margins: 8

      Column {
        anchors.fill: parent
        spacing: 6

        Flickable {
          width: parent.width
          height: 28
          contentWidth: brNavRow.implicitWidth
          contentHeight: 28
          flickableDirection: Flickable.HorizontalFlick
          clip: true
          Row {
            id: brNavRow
            spacing: 5
            StudioBtn { height: 26; active: true; text: "Open Project..."; onClicked: appStudio.pickSystemFolder() }
            StudioBtn { height: 26; text: "Open .tnz..."; onClicked: appStudio.pickSystemSceneFile() }
            StudioBtn { height: 26; text: "Up"; onClicked: appStudio.activateBrowseEntry("[..]") }
            StudioBtn { height: 26; text: "New Folder"; onClicked: appStudio.createProject("project_" + (appStudio.projects.length + 1)) }
          }
        }

        Text {
          width: parent.width
          elide: Text.ElideMiddle
          text: "Folder: " + appStudio.currentProjectDir
          color: "#CFCFCF"
          font.pixelSize: 11
        }

        Row {
          width: parent.width
          height: parent.height - 62
          spacing: 8

          Column {
            width: Math.min(150, parent.width * 0.34)
            spacing: 4
            Repeater {
              model: ["Tahoma2D", "Favorites", "History", "Projects", appStudio.currentProject]
              delegate: Rectangle {
                width: parent.width
                height: 26
                radius: 2
                color: modelData === appStudio.currentProject ? "#B85BA4" : "#343434"
                Text {
                  x: 8
                  anchors.verticalCenter: parent.verticalCenter
                  text: modelData
                  color: "#FFFFFF"
                  font.pixelSize: 11
                }
              }
            }
          }

          Flickable {
            width: parent.width - Math.min(150, parent.width * 0.34) - 8
            height: parent.height
            contentHeight: browserCol.implicitHeight
            clip: true

            Column {
              id: browserCol
              width: parent.width
              spacing: 4
              Repeater {
                model: ["drawings", "extras", "inputs", "outputs", "palettes", "scenes", "scripts", "stopmotion"]
                delegate: Rectangle {
                  width: parent.width
                  height: 26
                  radius: 2
                  color: "#383838"
                  border.color: "#4A4A4A"
                  border.width: 1
                  Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData + "   <DIR>"
                    color: "#E6E6E6"
                    font.pixelSize: 11
                  }
                }
              }
            }
          }
        }
      }
    }

    // 5. History Room (Undo / Redo edit history stack)
    Item {
      visible: root.activeRoom === "History"
      anchors.fill: parent
      anchors.margins: 8

      Column {
        anchors.fill: parent
        spacing: 6

        Row {
          spacing: 6
          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "History"
            color: "#E6E6E6"
            font.pixelSize: 12
            font.bold: true
          }
          StudioBtn {
            height: 26
            text: "Undo"
            onClicked: {
              appStudio.undo()
              root.stripRevision += 1
            }
          }
          StudioBtn {
            height: 26
            text: "Redo"
            onClicked: {
              appStudio.redo()
              root.stripRevision += 1
            }
          }
        }

        Flickable {
          width: parent.width
          height: parent.height - 34
          contentHeight: histCol.implicitHeight
          clip: true

          Column {
            id: histCol
            width: parent.width
            spacing: 4
            Repeater {
              model: root.historyEntries
              delegate: Rectangle {
                width: parent.width
                height: 28
                radius: 2
                color: index === root.historyEntries.length - 1 ? "#B85BA4" : "#383838"
                border.color: "#4D4D4D"
                border.width: 1
                Text {
                  x: 10
                  anchors.verticalCenter: parent.verticalCenter
                  text: (index + 1) + ". " + modelData
                  color: "#FFFFFF"
                  font.pixelSize: 12
                }
              }
            }
          }
        }
      }
    }
  }

  // Main Viewer area + red camera frame border
  Rectangle {
    id: deskFrame
    anchors.top: topRoomBar.bottom
    anchors.left: (root.isLandscape && (root.activeRoom === "FX" || root.activeRoom === "Timing"))
                  ? activeRoomPanel.right
                  : ((root.isLandscape && toolDock.visible) ? toolDock.right : parent.left)
    anchors.right: (root.isLandscape && root.activeRoom === "StopMotion")
                   ? activeRoomPanel.left
                   : levelStripPanel.left
    anchors.bottom: playbackBar.top
    color: "#2B2B2B"

    Item {
      id: viewerViewport
      anchors.fill: parent
      anchors.margins: 6
      clip: true

      Rectangle {
        id: cameraSheetFrame
        readonly property real camAspect: 16.0 / 9.0
        readonly property real baseW: Math.max(160, Math.min(viewerViewport.width, viewerViewport.height * camAspect))
        readonly property real baseH: Math.max(90, baseW / camAspect)
        width: baseW
        height: baseH
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.viewerPanX
        anchors.verticalCenterOffset: root.viewerPanY
        color: "transparent"
        border.color: root.isViewItemChecked("Camera Box") ? "#C83E3B" : "transparent"
        border.width: root.isViewItemChecked("Camera Box") ? 1 : 0
        transform: [
          Scale {
            origin.x: cameraSheetFrame.width / 2
            origin.y: cameraSheetFrame.height / 2
            xScale: root.viewerZoom * (root.flipH ? -1 : 1)
            yScale: root.viewerZoom * (root.flipV ? -1 : 1)
          },
          Rotation {
            origin.x: cameraSheetFrame.width / 2
            origin.y: cameraSheetFrame.height / 2
            angle: root.viewerAngle
          }
        ]

        SheetItem {
          id: sheet
          anchors.fill: parent
          anchors.margins: 1
          studio: appStudio
          showGrid: root.gridVisible
          showSafeArea: root.safeAreaVisible
          ruleOfThirds: root.optRuleOfThirds
          goldenRatio: root.optGoldenRatio
          fieldGuide: root.optFieldGuide
          sceneOverlay: root.optSceneOverlay
          showCameraBox: root.isViewItemChecked("Camera Box")
          showCameraBg: root.isViewItemChecked("Camera BG Color")
          showRasterBounds: root.isViewItemChecked("Raster Bounding Box")

          MouseArea {
            id: paintArea
      z: 10
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            preventStealing: false
            property bool drawing: false
            property real startX: 0.0
            property real startY: 0.0
            property real originX: 0.0
            property real originY: 0.0

            function toBuf(mx, my) {
              return Qt.point(
                mx / Math.max(1.0, sheet.width),
                my / Math.max(1.0, sheet.height)
              )
            }

            onPressed: (mouse) => {
                root.pinchActive = false
                root.lastStrokeStartMs = Date.now()
                const tLow = String(appStudio.activeTool || "").toLowerCase()
                if (tLow.indexOf("select") !== -1) {
                  selectMarquee.beginAt(mouse.x, mouse.y)
                } else if (tLow.indexOf("type") === -1 && tLow.indexOf("text") === -1) {
                  selectMarquee.visible = false
                  liveStrokePreview.startAt(mouse.x, mouse.y)
                }
              if (boardPinch.active)
                return
              if (appStudio.activeTool === "hand") {
                startX = mouse.x
                startY = mouse.y
                originX = root.viewerPanX
                originY = root.viewerPanY
              } else if (appStudio.activeTool === "zoom") {
                startY = mouse.y
                originY = root.viewerZoom
              } else if (appStudio.activeTool === "rotate") {
                startX = mouse.x
                originX = root.viewerAngle
              } else if (appStudio.activeTool === "type" && !root.typePromptOpen) {
                startX = mouse.x
                startY = mouse.y
                originX = root.typeTargetX
                originY = root.typeTargetY
              } else {
                const p = toBuf(mouse.x, mouse.y)
                drawing = true
                appStudio.beginStroke(p.x, p.y)
              }
            }

            onPositionChanged: (mouse) => {
                if (Math.hypot(mouse.x - root.lastPaintMoveX, mouse.y - root.lastPaintMoveY) < 1.5) return
                root.lastPaintMoveX = mouse.x
                const nowT = Date.now()
                if (nowT - root.lastPaintMs < 16) return
                root.lastPaintMs = nowT
                root.lastPaintMoveY = mouse.y
                const tMove = String(appStudio.activeTool || "").toLowerCase()
                if (tMove.indexOf("select") !== -1) {
                  selectMarquee.updateTo(mouse.x, mouse.y)
                } else if (tMove.indexOf("type") === -1 && tMove.indexOf("text") === -1) {
                  liveStrokePreview.addPoint(mouse.x, mouse.y)
                }
                if (root.pinchActive) return
              if (!pressed || boardPinch.active)
                return
              if (appStudio.activeTool === "hand") {
                root.viewerPanX = originX + (mouse.x - startX)
                root.viewerPanY = originY + (mouse.y - startY)
              } else if (appStudio.activeTool === "zoom") {
                root.viewerZoom = Math.max(0.25, Math.min(8.0, originY + (startY - mouse.y) * 0.005))
              } else if (appStudio.activeTool === "rotate") {
                root.viewerAngle = originX + (mouse.x - startX) * 0.4
              } else if (appStudio.activeTool === "type" && !root.typePromptOpen) {
                const effW = Math.max(1.0, sheet.width)
                const effH = Math.max(1.0, sheet.height)
                root.typeTargetX = Math.max(0.0, Math.min(1.0, originX + (mouse.x - startX) / effW))
                root.typeTargetY = Math.max(0.0, Math.min(1.0, originY + (mouse.y - startY) / effH))
                appStudio.movePlacedText(root.typeTargetX, root.typeTargetY, root.typeFontSize)
              } else if ((appStudio.activeTool === "selection" || appStudio.activeTool === "animate") &&
                         appStudio.hasPlacedImage()) {
                const p = toBuf(mouse.x, mouse.y)
                appStudio.movePlacedImage(p.x, p.y, 1.0)
              } else if (drawing) {
                const p = toBuf(mouse.x, mouse.y)
                if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
                  liveStrokePreview.clear()
                appStudio.endStroke()
                  drawing = false
                  root.stripRevision += 1
                } else {
                  appStudio.appendPoint(p.x, p.y)
                }
              }
            }

            onReleased: (mouse) => {
              if (appStudio.activeTool === "type" && !root.typePromptOpen && !boardPinch.active) {
                if (Math.hypot(mouse.x - startX, mouse.y - startY) < 10) {
                  const p = toBuf(mouse.x, mouse.y)
                  root.typeTargetX = Math.max(0.0, Math.min(1.0, p.x))
                  root.typeTargetY = Math.max(0.0, Math.min(1.0, p.y))
                  root.typePromptOpen = true
                  typeTextInput.forceActiveFocus()
                }
                return
              }
              if (drawing) {
                liveStrokePreview.clear()
                appStudio.endStroke()
                drawing = false
                root.stripRevision += 1
                const nextHist = root.historyEntries.slice(-29)
                nextHist.push(appStudio.activeTool + " on Frame " + (appStudio.currentFrame + 1))
                root.historyEntries = nextHist
              }
            }

            onCanceled: {
              if (drawing) {
                liveStrokePreview.clear()
                appStudio.endStroke()
                drawing = false
              }
            }
          }


    Rectangle {
      id: selectMarquee
      z: 12
      visible: false
      color: "#224a90e2"
      border.color: "#4a90e2"
      border.width: 1.5
      property real startX: 0
      property real startY: 0

      function beginAt(x, y) {
        startX = x
        startY = y
        this.x = x
        this.y = y
        width = 0
        height = 0
        visible = true
      }

      function updateTo(x, y) {
        if (!visible)
          return
        this.x = Math.min(startX, x)
        this.y = Math.min(startY, y)
        width = Math.abs(x - startX)
        height = Math.abs(y - startY)
      }

      property real origW: 0
      property real origH: 0

      Rectangle {
        id: resizeCornerHandle
        width: 18
        height: 18
        radius: 3
        color: "#4a90e2"
        border.color: "#ffffff"
        border.width: 1.5
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: -9
        visible: selectMarquee.visible && selectMarquee.width >= 8 && selectMarquee.height >= 8

        MouseArea {
          anchors.fill: parent
          anchors.margins: -8
          preventStealing: true
          property real pressGlobalX: 0
          property real pressGlobalY: 0
          onPressed: (mouse) => {
            const pt = mapToItem(paintArea, mouse.x, mouse.y)
            pressGlobalX = pt.x
            pressGlobalY = pt.y
            selectMarquee.origW = selectMarquee.width
            selectMarquee.origH = selectMarquee.height
          }
          onPositionChanged: (mouse) => {
            const pt = mapToItem(paintArea, mouse.x, mouse.y)
            selectMarquee.width = Math.max(8, selectMarquee.origW + (pt.x - pressGlobalX))
            selectMarquee.height = Math.max(8, selectMarquee.origH + (pt.y - pressGlobalY))
          }
          onReleased: {
            if (paintArea.width > 0 && paintArea.height > 0 &&
                selectMarquee.origW >= 4 && selectMarquee.origH >= 4) {
              appStudio.resizeSelectionRegion(
                  selectMarquee.x / paintArea.width,
                  selectMarquee.y / paintArea.height,
                  selectMarquee.origW / paintArea.width,
                  selectMarquee.origH / paintArea.height,
                  selectMarquee.width / paintArea.width,
                  selectMarquee.height / paintArea.height)
              root.stripRevision += 1
            }
          }
        }
      }
    }




    Popup {
      id: deleteFramesPopup
      anchors.centerIn: parent
      width: 280
      modal: true
      padding: 14

      Column {
        width: parent.width
        spacing: 10

        Text {
          text: "Delete Frame Range (1-based)"
          font.bold: true
        }

        Row {
          spacing: 8
          TextField {
            id: delFromField
            width: 110
            placeholderText: "From (e.g. 90)"
            inputMethodHints: Qt.ImhDigitsOnly
            text: "90"
          }
          TextField {
            id: delToField
            width: 110
            placeholderText: "To (e.g. 90)"
            inputMethodHints: Qt.ImhDigitsOnly
            text: "90"
          }
        }

        Row {
          spacing: 8
          Rectangle {
            width: 84
            height: 28
            radius: 4
            color: "#3a3d42"
            border.color: "#5a5f66"
            border.width: 1
            Text {
              anchors.centerIn: parent
              text: "Delete"
              color: "#e6e6e6"
              font.pixelSize: 12
            }
            MouseArea {
              anchors.fill: parent
              onClicked: {
                const a = parseInt(delFromField.text, 10)
                const b = parseInt(delToField.text, 10)
                if (!isNaN(a)) {
                  appStudio.deleteFrameRange(a, isNaN(b) ? a : b)
                  root.stripRevision += 1
                  root.statusBanner = "Deleted frames " + a + "–" + (isNaN(b) ? a : b)
                }
                deleteFramesPopup.close()
              }
            }
          }
          Rectangle {
            width: 84
            height: 28
            radius: 4
            color: "#2b2d30"
            border.color: "#4a4e54"
            border.width: 1
            Text {
              anchors.centerIn: parent
              text: "Cancel"
              color: "#cccccc"
              font.pixelSize: 12
            }
            MouseArea {
              anchors.fill: parent
              onClicked: deleteFramesPopup.close()
            }
          }
        }
      }
    }

    Canvas {
      id: liveStrokePreview
      anchors.fill: paintArea
      z: 11
      renderStrategy: Canvas.Cooperative
      property bool needsClear: false
      property bool hasLast: false
      property real lastX: 0
      property real lastY: 0
      property real curX: 0
      property real curY: 0
      property bool isDot: false

      function startAt(x, y) {
        if (root.pinchActive) {
          clear()
          return
        }
        const sx = width > 0 ? (Math.round((x / width) * 1280.0) / 1280.0) * width : x
        const sy = height > 0 ? (Math.round((y / height) * 720.0) / 720.0) * height : y
        hasLast = true
        lastX = sx
        lastY = sy
        curX = sx
        curY = sy
        isDot = true
        requestPaint()
      }

      function addPoint(x, y) {
        if (root.pinchActive || !hasLast)
          return
        if (Math.hypot(x - curX, y - curY) < 1.25)
          return
        const sx = width > 0 ? (Math.round((x / width) * 1280.0) / 1280.0) * width : x
        const sy = height > 0 ? (Math.round((y / height) * 720.0) / 720.0) * height : y
        lastX = curX
        lastY = curY
        curX = sx
        curY = sy
        isDot = false
        requestPaint()
      }

      function clear() {
        hasLast = false
        isDot = false
        needsClear = true
        requestPaint()
      }

      onPaint: {
        const ctx = getContext("2d")
        if (needsClear) {
          ctx.clearRect(0, 0, width, height)
          needsClear = false
        }
        if (!hasLast)
          return
        const toolLow = String(appStudio.activeTool || "").toLowerCase()
        if (toolLow.indexOf("eras") !== -1 || toolLow.indexOf("fill") !== -1 ||
            toolLow.indexOf("type") !== -1 || toolLow.indexOf("text") !== -1 ||
            toolLow.indexOf("select") !== -1)
          return
        const lw = Math.max(1.0, appStudio.brushSize * (width / 1280.0))
        ctx.save()
        ctx.fillStyle = String(appStudio.brushColor)
        ctx.strokeStyle = String(appStudio.brushColor)
        if (isDot) {
          ctx.beginPath()
          ctx.arc(curX, curY, Math.max(0.75, lw * 0.5), 0, Math.PI * 2.0)
          ctx.fill()
        } else {
          ctx.lineWidth = lw
          ctx.lineCap = "round"
          ctx.lineJoin = "round"
          ctx.beginPath()
          ctx.moveTo(lastX, lastY)
          ctx.lineTo(curX, curY)
          ctx.stroke()
        }
        ctx.restore()
      }
    }

    MultiPointTouchArea {
      id: boardTwoFingerTouch
      anchors.fill: parent
      z: 0
      mouseEnabled: false
      minimumTouchPoints: 2
      maximumTouchPoints: 2

      property real startDist: 1.0
      property real startZoom: 1.0
      property real startPanX: 0.0
      property real startPanY: 0.0
      property real startMidX: 0.0
      property real startMidY: 0.0

      onPressed: (touchPoints) => {
        if (touchPoints.length < 2)
          return
        root.pinchActive = true
        const p0 = touchPoints[0]
        const p1 = touchPoints[1]
        startDist = Math.max(12.0, Math.hypot(p1.sceneX - p0.sceneX, p1.sceneY - p0.sceneY))
        startZoom = Math.max(0.25, root.viewerZoom)
        startPanX = root.viewerPanX
        startPanY = root.viewerPanY
        startMidX = (p0.sceneX + p1.sceneX) * 0.5
        startMidY = (p0.sceneY + p1.sceneY) * 0.5
        if ((Date.now() - root.lastStrokeStartMs) < 600) {
          appStudio.endStroke()
          appStudio.undo()
          root.lastStrokeStartMs = 0
          root.stripRevision += 1
        }
        if (typeof drawing !== "undefined")
          drawing = false
      }

      onUpdated: (touchPoints) => {
        if (touchPoints.length < 2)
          return
        const p0 = touchPoints[0]
        const p1 = touchPoints[1]
        const dist = Math.max(12.0, Math.hypot(p1.sceneX - p0.sceneX, p1.sceneY - p0.sceneY))
        const nextZoom = Math.max(0.25, Math.min(8.0, startZoom * (dist / startDist)))
        if (Math.abs(nextZoom - root.viewerZoom) > 0.002)
          root.viewerZoom = nextZoom
        const midX = (p0.sceneX + p1.sceneX) * 0.5
        const midY = (p0.sceneY + p1.sceneY) * 0.5
        root.viewerPanX = startPanX + (midX - startMidX)
        root.viewerPanY = startPanY + (midY - startMidY)
      }

      onReleased: (touchPoints) => {
        if (root.pinchActive) {
          root.pinchActive = false
          root.statusBanner = "Zoom: " + Math.round(root.viewerZoom * 100) + "%"
        }
      }

      onCanceled: {
        root.pinchActive = false
      }
    }
        }
      }

      Canvas {
        id: viewerRulers
        visible: root.isViewItemChecked("Ruler")
        anchors.fill: parent
        z: 7
        onPaint: {
          const ctx = getContext("2d")
          ctx.clearRect(0, 0, width, height)
          const z = Math.max(0.25, Math.min(8.0, root.viewerZoom))
          const barSize = Math.max(12, Math.min(24, Math.round(14 + z * 2.5)))
          const majorTickLen = Math.max(6, Math.min(18, Math.round(7 + z * 3.0)))
          const minorTickLen = Math.max(3, Math.round(majorTickLen * 0.5))
          const tickWidth = Math.max(0.8, Math.min(2.2, 0.8 + z * 0.35))
          const step = Math.max(8, 22 * z)

          ctx.fillStyle = "rgba(38, 38, 38, 0.92)"
          ctx.fillRect(0, 0, width, barSize)
          ctx.fillRect(0, 0, barSize, height)

          ctx.strokeStyle = "rgba(188, 188, 188, 0.88)"
          ctx.lineWidth = tickWidth

          let idx = 0
          for (let x = barSize; x < width; x += step, ++idx) {
            const len = (idx % 5 === 0) ? majorTickLen : minorTickLen
            ctx.beginPath()
            ctx.moveTo(x, barSize)
            ctx.lineTo(x, barSize - len)
            ctx.stroke()
          }

          idx = 0
          for (let y = barSize; y < height; y += step, ++idx) {
            const len = (idx % 5 === 0) ? majorTickLen : minorTickLen
            ctx.beginPath()
            ctx.moveTo(barSize, y)
            ctx.lineTo(barSize - len, y)
            ctx.stroke()
          }
        }
        Connections {
          target: root
          function onViewerZoomChanged() { viewerRulers.requestPaint() }
          function onViewChecksChanged() { viewerRulers.requestPaint() }
        }
      }

      Canvas {
        id: verticalGuideLine
        visible: root.isViewItemChecked("Guide")
        anchors.fill: parent
        z: 6
        onPaint: {
          const ctx = getContext("2d")
          ctx.clearRect(0, 0, width, height)
          ctx.strokeStyle = "rgba(78, 145, 235, 0.88)"
          ctx.lineWidth = 1
          ctx.setLineDash([2, 3])
          const gx = Math.round(cameraSheetFrame.x + cameraSheetFrame.width * 0.72) + 0.5
          ctx.beginPath()
          ctx.moveTo(gx, 0)
          ctx.lineTo(gx, height)
          ctx.stroke()
        }
        Connections {
          target: cameraSheetFrame
          function onXChanged() { verticalGuideLine.requestPaint() }
          function onWidthChanged() { verticalGuideLine.requestPaint() }
        }
        Connections {
          target: root
          function onViewerZoomChanged() { verticalGuideLine.requestPaint() }
          function onViewerPanXChanged() { verticalGuideLine.requestPaint() }
          function onOptSceneOverlayChanged() { verticalGuideLine.requestPaint() }
        }
      }

      PinchHandler {
        id: boardPinch
        target: null
        minimumScale: 0.25
        maximumScale: 8.0
        property real startZoom: 1.0
        property real startPinchScale: 1.0
        property real startPanX: 0.0
        property real startPanY: 0.0
        property int startFontSz: 42
        property real startTypeX: 0.5
        property real startTypeY: 0.5
        property point startCentroid: Qt.point(0, 0)
        onActiveChanged: {
          if (active) {
            paintArea.drawing = false
            startZoom = root.viewerZoom
            startPinchScale = 1.0
            startPanX = root.viewerPanX
            startPanY = root.viewerPanY
            startFontSz = root.typeFontSize
            startTypeX = root.typeTargetX
            startTypeY = root.typeTargetY
            startCentroid = centroid.position
            appStudio.endStroke()
          }
        }
        onActiveScaleChanged: {
          if (!active)
            return
          if (appStudio.activeTool === "type") {
            root.typeFontSize = Math.max(8, Math.min(320, Math.round(startFontSz * activeScale)))
            typeSizeInput.text = String(root.typeFontSize)
            appStudio.movePlacedText(root.typeTargetX, root.typeTargetY, root.typeFontSize)
          } else {
            root.viewerZoom = Math.max(0.25, Math.min(8.0, startZoom * activeScale))
          }
        }
        onCentroidChanged: {
          if (!active)
            return
          const dx = centroid.position.x - startCentroid.x
          const dy = centroid.position.y - startCentroid.y
          if (appStudio.activeTool === "type") {
            const zScale = Math.max(0.25, root.viewerZoom)
            root.typeTargetX = Math.max(0.0, Math.min(1.0, startTypeX + dx / Math.max(1.0, sheet.width * zScale)))
            root.typeTargetY = Math.max(0.0, Math.min(1.0, startTypeY + dy / Math.max(1.0, sheet.height * zScale)))
            appStudio.movePlacedText(root.typeTargetX, root.typeTargetY, root.typeFontSize)
          } else {
            root.viewerPanX = startPanX + dx
            root.viewerPanY = startPanY + dy
          }
        }
      }

    }
  }

  // Right-side Tahoma2D Level Strip (0001, 0002, ... live thumbnails)
  Rectangle {
    id: levelStripPanel
    anchors.top: topRoomBar.bottom
    anchors.right: parent.right
    anchors.bottom: playbackBar.top
    width: root.stripOpen ? 76 : 0
    visible: root.stripOpen
    color: "#262626"
    border.color: "#181818"
    border.width: 1
    clip: true

    Flickable {
      anchors.fill: parent
      anchors.margins: 4
      contentHeight: stripCol.implicitHeight
      clip: true

      Column {
        id: stripCol
        width: parent.width
        spacing: 6

        Repeater {
          model: appStudio.frameCount
          delegate: Rectangle {
            width: stripCol.width
            height: 58
            color: index === appStudio.currentFrame ? "#4E7FB8" : "#363636"
            border.color: index === appStudio.currentFrame ? "#C83E3B" : "#4E4E4E"
            border.width: index === appStudio.currentFrame ? 2 : 1

            Image {
              x: 2
              y: 2
              width: parent.width - 4
              height: 38
              fillMode: Image.PreserveAspectFit
              cache: false
              source: "image://levelstrip/" + index + "?rev=" + root.stripRevision
            }

            Text {
              anchors.right: parent.right
              anchors.rightMargin: 4
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 2
              text: root.pad4(index + 1)
              color: "#E6E6E6"
              font.pixelSize: 10
              font.bold: true
            }

            MouseArea {
              anchors.fill: parent
              onClicked: appStudio.currentFrame = index
            }
          }
        }

        StudioBtn {
          width: stripCol.width
          height: 32
          text: "+ Draw"
          onClicked: {
            appStudio.addFrame()
            root.stripRevision += 1
          }
        }
      }
    }
  }

  // Viewer playback, keyframe, zoom/flip, FPS, and timecode strip
  Rectangle {
    id: playbackBar
    anchors.left: (root.isLandscape && (root.activeRoom === "FX" || root.activeRoom === "Timing"))
                  ? activeRoomPanel.right
                  : (root.isLandscape ? toolDock.right : parent.left)
    anchors.right: parent.right
    height: root.isLandscape ? 38 : 60
    color: "#2C2C2C"
    border.color: "#1B1B1B"
    border.width: 1
    anchors.bottom: root.isLandscape ? flipbookDrawer.top : toolDock.top
    z: 15

    Flickable {
      x: 6
      y: 4
      width: parent.width - 12
      height: 32
      contentWidth: playRow.implicitWidth
      contentHeight: 32
      flickableDirection: Flickable.HorizontalFlick
      clip: true

      Row {
        id: playRow
        spacing: 4

        StudioBtn {
          height: 30
          text: "|<"
          onClicked: appStudio.currentFrame = 0
        }
        StudioBtn {
          height: 30
          text: "<|"
          onClicked: appStudio.currentFrame = Math.max(0, appStudio.currentFrame - 1)
        }
        StudioBtn {
          height: 30
          active: appStudio.playing
          text: appStudio.playing ? "||" : "Play"
          onClicked: {
            root.holdTick = 0
            appStudio.togglePlay()
          }
        }
        StudioBtn {
          height: 30
          active: root.loopEnabled
          text: "Loop"
          onClicked: root.loopEnabled = !root.loopEnabled
        }
        StudioBtn {
          height: 30
          active: root.pingPong
          text: "PingPong"
          onClicked: root.pingPong = !root.pingPong
        }
      Row {
        id: inlineFpsControl
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        StudioBtn {
          width: 20
          height: 22
          leftPadding: 0
          rightPadding: 0
          text: "-"
          onClicked: {
            appStudio.fps = Math.max(1, appStudio.fps - 1)
            root.statusBanner = "FPS: " + appStudio.fps
          }
        }
        TextField {
          id: liveFpsField
          width: 34
          height: 22
          padding: 1
          color: "#FFFFFF"
          font.pixelSize: 11
          horizontalAlignment: Text.AlignHCenter
          inputMethodHints: Qt.ImhDigitsOnly
          text: String(appStudio.fps)
          onEditingFinished: {
            const v = parseInt(text)
            if (!isNaN(v))
              appStudio.fps = Math.max(1, Math.min(120, v))
            text = String(appStudio.fps)
            root.statusBanner = "FPS: " + appStudio.fps
          }
          background: Rectangle {
            radius: 2
            color: "#1F1F1F"
            border.color: "#B85BA4"
            border.width: 1
          }
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "fps"
          color: "#CCCCCC"
          font.pixelSize: 10
        }
        StudioBtn {
          width: 20
          height: 22
          leftPadding: 0
          rightPadding: 0
          text: "+"
          onClicked: {
            appStudio.fps = Math.min(120, appStudio.fps + 1)
            root.statusBanner = "FPS: " + appStudio.fps
          }
        }
      }
      Row {
        id: inlineFrameCountControl
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        StudioBtn {
          width: 20
          height: 22
          leftPadding: 0
          rightPadding: 0
          text: "-"
          onClicked: {
            appStudio.setTargetFrameCount(appStudio.frameCount - 1)
            root.loopEnd = appStudio.frameCount - 1
            root.stripRevision += 1
            root.statusBanner = "Frames: " + appStudio.frameCount + " (" + appStudio.fps + " fps)"
          }
        }
        TextField {
          id: liveFrameCountField
          width: 38
          height: 22
          padding: 1
          color: "#FFFFFF"
          font.pixelSize: 11
          horizontalAlignment: Text.AlignHCenter
          inputMethodHints: Qt.ImhDigitsOnly
          text: String(appStudio.frameCount)
          onEditingFinished: {
            const v = parseInt(text)
            if (!isNaN(v)) {
              appStudio.setTargetFrameCount(v)
              root.loopEnd = appStudio.frameCount - 1
              root.stripRevision += 1
            }
            text = String(appStudio.frameCount)
            root.statusBanner = "Frames: " + appStudio.frameCount + " (" + appStudio.fps + " fps)"
          }
          background: Rectangle {
            radius: 2
            color: "#1F1F1F"
            border.color: "#B85BA4"
            border.width: 1
          }
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "fr"
          color: "#CCCCCC"
          font.pixelSize: 10
        }
        StudioBtn {
          width: 20
          height: 22
          leftPadding: 0
          rightPadding: 0
          text: "+"
          onClicked: {
            appStudio.setTargetFrameCount(appStudio.frameCount + 1)
            root.loopEnd = appStudio.frameCount - 1
            root.stripRevision += 1
            root.statusBanner = "Frames: " + appStudio.frameCount + " (" + appStudio.fps + " fps)"
          }
        }
      }
      Row {
        id: inlineLevelNameControl
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "lvl"
          color: "#CCCCCC"
          font.pixelSize: 10
        }
        TextField {
          id: liveLevelNameField
          width: 48
          height: 22
          padding: 1
          color: "#FFFFFF"
          font.pixelSize: 11
          horizontalAlignment: Text.AlignHCenter
          text: root.smLevelName
          onEditingFinished: {
            const cleaned = text.trim()
            if (cleaned.length > 0)
              root.smLevelName = cleaned
            text = root.smLevelName
            root.stripRevision += 1
            root.statusBanner = "Level: " + root.smLevelName
          }
          background: Rectangle {
            radius: 2
            color: "#1F1F1F"
            border.color: "#B85BA4"
            border.width: 1
          }
        }
      }



        StudioBtn {
          height: 30
          text: "|>"
          onClicked: appStudio.currentFrame = Math.min(appStudio.frameCount - 1, appStudio.currentFrame + 1)
        StudioBtn {
          height: 30
          text: ">|"
          onClicked: appStudio.currentFrame = Math.max(0, appStudio.frameCount - 1)
        }
        StudioBtn {
          height: 30
          active: !root.audioMuted
          text: root.audioMuted ? "Muted" : "Audio"
          onClicked: root.audioMuted = !root.audioMuted
        }
        StudioBtn {
          height: 30
          text: "<"
          onClicked: appStudio.currentFrame = Math.max(0, appStudio.currentFrame - 1)
        }
        StudioBtn {
          height: 30
          active: !!root.keyframes[appStudio.currentFrame]
          text: "<>"
          onClicked: {
            const copy = Object.assign({}, root.keyframes)
            copy[appStudio.currentFrame] = !copy[appStudio.currentFrame]
            root.keyframes = copy
          }
        }
        StudioBtn {
          height: 30
          text: ">"
          onClicked: appStudio.currentFrame = Math.min(appStudio.frameCount - 1, appStudio.currentFrame + 1)
        }
        StudioBtn {
          height: 30
          active: root.flipH
          text: "Flip H"
          onClicked: root.flipH = !root.flipH
        }
        StudioBtn {
          height: 30
          active: root.flipV
          text: "Flip V"
          onClicked: root.flipV = !root.flipV
        }
        StudioBtn {
          id: fpsBtn
          height: 30
          active: root.valueDialogMode === "fps"
          text: "FPS " + appStudio.fps + "/" + appStudio.fps
          MouseArea {
            anchors.fill: parent
            preventStealing: true
            pressAndHoldInterval: 400
            onClicked: appStudio.fps = (appStudio.fps === 24 ? 12 : 24)
            onPressAndHold: {
              valueInput.text = String(appStudio.fps)
              holdInput.text = (root.holdFor(appStudio.currentFrame) / Math.max(1, appStudio.fps)).toFixed(2)
              root.valueDialogMode = "fps"
              valueInput.forceActiveFocus()
            }
          }
        }
      }
    }

    Text {
      anchors.right: parent.right
      anchors.rightMargin: 8
      y: root.isLandscape ? 12 : 40
      color: "#CFCFCF"
      font.pixelSize: 11
      font.family: "monospace"
      text: root.formatTimecode(appStudio.currentFrame)
    }
  }

  // Tool dock (vertical left rail in landscape, horizontal bottom bar in portrait)
  }

  Row {
    id: frameActionRow
    z: 60
    spacing: 4
    anchors.left: parent.left
    anchors.leftMargin: 8
    anchors.bottom: toolDock.top
    anchors.bottomMargin: 4
    Rectangle {
      id: removeFrameBtn
      width: 58
      height: 24
      radius: 3
      color: remMa.pressed ? "#4f7cc4" : "#2d3035"
      border.color: remMa.pressed ? "#a8c7fa" : "#525760"
      border.width: 1
      Text {
        anchors.centerIn: parent
        text: "- Frame"
        color: remMa.pressed ? "#ffffff" : "#dcdcdc"
        font.pixelSize: 10
        font.bold: remMa.pressed
      }
      MouseArea {
        id: remMa
        anchors.fill: parent
        preventStealing: true
        onClicked: {
          const cur = (typeof appStudio.currentFrame === "number")
              ? (appStudio.currentFrame + 1)
              : 1
          appStudio.deleteFrameRange(cur, cur)
          root.stripRevision += 1
          root.statusBanner = "Removed frame " + cur
        }
      }
    }
    Rectangle {
      id: dupFrameBtn
      width: 50
      height: 24
      radius: 3
      color: dupMa.pressed ? "#4f7cc4" : "#2d3035"
      border.color: dupMa.pressed ? "#a8c7fa" : "#525760"
      border.width: 1
      Text {
        anchors.centerIn: parent
        text: "+ Dup"
        color: dupMa.pressed ? "#ffffff" : "#dcdcdc"
        font.pixelSize: 10
        font.bold: dupMa.pressed
      }
      MouseArea {
        id: dupMa
        anchors.fill: parent
        preventStealing: true
        onClicked: {
          const cur = (typeof appStudio.currentFrame === "number")
              ? (appStudio.currentFrame + 1)
              : 1
          appStudio.duplicateFrameRange(cur, cur)
          root.stripRevision += 1
          root.statusBanner = "Duplicated frame " + cur
        }
      }
    }
    Rectangle {
      id: dup2FrameBtn
      width: 44
      height: 24
      radius: 3
      color: dup2Ma.pressed ? "#4f7cc4" : "#2d3035"
      border.color: dup2Ma.pressed ? "#a8c7fa" : "#525760"
      border.width: 1
      Text {
        anchors.centerIn: parent
        text: "+ 2x"
        color: dup2Ma.pressed ? "#ffffff" : "#dcdcdc"
        font.pixelSize: 10
        font.bold: dup2Ma.pressed
      }
      MouseArea {
        id: dup2Ma
        anchors.fill: parent
        preventStealing: true
        onClicked: {
          const cur = (typeof appStudio.currentFrame === "number")
              ? (appStudio.currentFrame + 1)
              : 1
          appStudio.duplicateFrameRange(cur, cur, 2)
          root.stripRevision += 1
          root.statusBanner = "Duplicated frame " + cur + " (2x)"
        }
      }
    }
  }

  Rectangle {
    id: toolDock
    visible: root.activeRoom !== "FX" && root.activeRoom !== "Browser"
    x: 0
    y: root.isLandscape ? topRoomBar.height : (parent.height - flipbookDrawer.height - height)
    width: root.isLandscape ? 88 : parent.width
    height: root.isLandscape ? (parent.height - topRoomBar.height - flipbookDrawer.height) : 46
    color: "#363636"
    border.color: "#1F1F1F"
    border.width: 1
    z: 15

    Flickable {
      x: 6
      y: 6
      width: parent.width - 12
      height: parent.height - 12
      contentWidth: root.isLandscape ? width : pillRow.implicitWidth
      contentHeight: root.isLandscape ? pillRow.implicitHeight : 34
      flickableDirection: root.isLandscape ? Flickable.VerticalFlick : Flickable.HorizontalFlick
      boundsBehavior: Flickable.StopAtBounds
      clip: true

      Grid {
        id: pillRow
        columns: root.isLandscape ? 1 : 60
        spacing: 5

        Rectangle {
          width: 34
          height: 34
          radius: 4
          color: appStudio.brushColor
          border.color: "#DCDCDC"
          border.width: 2
          MouseArea {
            anchors.fill: parent
            onClicked: root.paletteOpen = !root.paletteOpen
          }
        }

        Repeater {
          model: [
            { id: "animate", label: "Animate" },
            { id: "selection", label: "Select" },
            { id: "brush", label: "Brush" },
            { id: "rect", label: "Geometric" },
            { id: "line", label: "Line" },
            { id: "ellipse", label: "Ellipse" },
            { id: "type", label: "Type" },
            { id: "fill", label: "Fill" },
            { id: "paintbrush", label: "Paint Brush" },
            { id: "eraser", label: "Eraser" },
            { id: "tape", label: "Tape" },
            { id: "stylepicker", label: "Style Pick" },
            { id: "rgbpicker", label: "RGB Pick" },
            { id: "perspective", label: "Persp Grid" },
            { id: "symmetry", label: "Symmetry" },
            { id: "ruler", label: "Ruler" },
            { id: "controlpoint", label: "Ctrl Pt" },
            { id: "pinch", label: "Pinch" },
            { id: "pump", label: "Pump" },
            { id: "magnet", label: "Magnet" },
            { id: "bender", label: "Bender" },
            { id: "iron", label: "Iron" },
            { id: "cutter", label: "Cutter" },
            { id: "skeleton", label: "Skeleton" },
            { id: "plastic", label: "Plastic" },
            { id: "hook", label: "Hook" },
          ]
          delegate: StudioBtn {
            active: (modelData.id === "symmetry" && appStudio.symmetryEnabled) ||
                    (modelData.id === "perspective" && appStudio.perspectiveGrid) ||
                    appStudio.activeTool === modelData.id
            text: modelData.label
            onClicked: {
              if (modelData.id === "symmetry")
                appStudio.symmetryEnabled = !appStudio.symmetryEnabled
              else if (modelData.id === "perspective")
                appStudio.perspectiveGrid = !appStudio.perspectiveGrid
              else
                if (modelData.id !== "type") root.typePromptOpen = false; appStudio.activeTool = modelData.id
            }
          }
        }
        StudioBtn {
          id: toolOverflowBtn
          active: root.overflowToolsOpen
          text: "︾"
          onClicked: root.overflowToolsOpen = !root.overflowToolsOpen
        }
        StudioBtn {
          active: appStudio.onionSkin
          text: "Onion"
          onClicked: appStudio.onionSkin = !appStudio.onionSkin
        }
        StudioBtn {
          active: root.gridVisible
          text: "Grid"
          onClicked: root.gridVisible = !root.gridVisible
        }
        StudioBtn {
          text: "Undo"
          onClicked: {
            appStudio.undo()
            root.stripRevision += 1
          }
        }
        StudioBtn {
          text: "Redo"
          onClicked: {
            appStudio.redo()
            root.stripRevision += 1
          }
        }
      }
    }
  }

  // Bottom Timeline / Xsheet bar with Scene Depth, Column J, Red/Green onion marker, and status bar
  Rectangle {
    id: flipbookDrawer
    x: 0
    anchors.bottom: parent.bottom
    width: parent.width
    height: root.drawerOpen ? (root.isLandscape ? 68 : 92) : 22
    color: "#2E2E2E"
    border.color: "#1F1F1F"
    border.width: 1
    clip: true
    z: 15

    Text {
      visible: root.drawerOpen
      x: 8
      y: 3
      text: "Scene Depth: Main"
      color: "#C8C8C8"
      font.pixelSize: 10
      font.bold: true
    }

    Flickable {
      visible: root.drawerOpen
      x: 6
      y: 18
      width: parent.width - 12
      height: 50
      contentWidth: frameRow.implicitWidth
      contentHeight: 50
      flickableDirection: Flickable.HorizontalFlick
      boundsBehavior: Flickable.StopAtBounds
      clip: true

      Row {
        id: frameRow
        y: 12
        spacing: 5

        // Column J header with eye & lock toggles
        Rectangle {
          width: 68
          height: 34
          radius: 3
          color: "#4E7FB8"
          border.color: "#8AB4E8"
          border.width: 1

          Row {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 4
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: root.currentLevelName()
              color: "#FFFFFF"
              font.pixelSize: 12
              font.bold: true
              MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                onClicked: root.nextLevelName()
                onPressAndHold: {
                  root.levelNameIndex = 0
                  root.smLevelName = "A"
                }
              }
            }
            StudioBtn {
              height: 22
              implicitWidth: 22
              leftPadding: 2
              rightPadding: 2
              active: root.colVisible
              text: "V"
              onClicked: root.colVisible = !root.colVisible
            }
            StudioBtn {
              height: 22
              implicitWidth: 22
              leftPadding: 2
              rightPadding: 2
              active: root.colLocked
              text: "L"
              onClicked: root.colLocked = !root.colLocked
            }
          }
        }

        StudioBtn {
          active: root.holdFor(appStudio.currentFrame) === 1
          text: "1s"
          onClicked: root.setHoldFor(appStudio.currentFrame, 1)
        }
        StudioBtn {
          active: root.holdFor(appStudio.currentFrame) === 2
          text: "2s"
          onClicked: root.setHoldFor(appStudio.currentFrame, 2)
        }
        StudioBtn {
          active: root.holdFor(appStudio.currentFrame) === 3
          text: "3s"
          onClicked: root.setHoldFor(appStudio.currentFrame, 3)
        }
        StudioBtn {
          text: "[ F" + (root.loopStart + 1)
          onClicked: {
            root.loopStart = appStudio.currentFrame
            if (root.loopEnd >= 0 && root.loopEnd < root.loopStart)
              root.loopEnd = root.loopStart
          }
        }
        StudioBtn {
          text: "F" + Math.max(appStudio.frameCount, root.effectiveLoopEnd() + 1) + " ]"
          onClicked: {
            root.loopEnd = appStudio.currentFrame
            if (root.loopStart > root.loopEnd)
              root.loopStart = root.loopEnd
          }
        }
        StudioBtn {
          active: !!root.navTags[appStudio.currentFrame]
          text: "Tag"
          onClicked: root.toggleTag(appStudio.currentFrame)
        }

        Repeater {
          model: appStudio.frameCount
          delegate: Item {
            width: 82
            height: 34

            // Red/green split onion-skin pill above the active frame cell
            Row {
              visible: index === appStudio.currentFrame && appStudio.onionSkin
              anchors.horizontalCenter: parent.horizontalCenter
              y: -11
              spacing: 0
              Rectangle { width: 10; height: 9; radius: 4; color: "#D9383A" }
              Rectangle { width: 10; height: 9; radius: 4; color: "#2B9348" }
            }

            Rectangle {
              anchors.fill: parent
              radius: 3
              color: index === appStudio.currentFrame ? "#B85BA4" : "#404040"
              border.color: index === appStudio.currentFrame ? "#C47AB7" : "#5A5A5A"
              border.width: 1

              Text {
                anchors.centerIn: parent
                text: (index === root.loopStart ? "[" : "") +
                      (root.navTags[index] ? "* " : "") +
                      (index + 1) + " " + root.holdSeconds(root.holdFor(index)) +
                      (index === root.effectiveLoopEnd() ? "]" : "")
                color: index === appStudio.currentFrame ? "#FFFFFF" : "#DCDCDC"
                font.pixelSize: 11
                font.bold: true
              }

              MouseArea {
                anchors.fill: parent
                onClicked: appStudio.currentFrame = index
              }
            }
          }
        }

        StudioBtn {
          active: true
          text: "+ Frame"
          onClicked: {
            appStudio.addFrame()
            root.stripRevision += 1
          }
        }
      }
    }

    // Bottom status bar ("<Tool> | Scene: <name> | <N> Frames | Level: J")
    Rectangle {
      x: 0
      anchors.bottom: parent.bottom
      width: parent.width
      height: 20
      color: "#222222"
      border.color: "#161616"
      border.width: 1

      Text {
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        color: "#BDBDBD"
        font.pixelSize: 10
        text: root.statusBanner.length ? root.statusBanner : (appStudio.activeTool + " tool active")
      }

      Text {
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        color: "#BDBDBD"
        font.pixelSize: 10
        text: "Scene: " + root.currentSceneName() + " | " + appStudio.frameCount + " Frames | Level: J"
      }
    }
  }

  // Style Editor & Palette popover (Color | Raster | Texture | Vector | Settings + Alpha + Swatches)
  MouseArea {
    anchors.fill: parent
    visible: root.overflowToolsOpen
    z: 34
    onClicked: root.overflowToolsOpen = false
  }

  Rectangle {
    id: overflowToolsPopup
    visible: root.overflowToolsOpen
    width: 176
    height: 152
    radius: 4
    color: "#2F2F2F"
    border.color: "#5A5A5A"
    border.width: 1
    anchors.left: root.isLandscape ? toolDock.right : parent.left
    anchors.leftMargin: 8
    anchors.bottom: root.isLandscape ? playbackBar.top : toolDock.top
    anchors.bottomMargin: 4
    z: 35

    Column {
      anchors.fill: parent
      anchors.margins: 6
      spacing: 4

      Repeater {
        model: [
          { id: "plastic", label: "Plastic Tool" },
          { id: "zoom", label: "Zoom Tool" },
          { id: "rotate", label: "Rotate Tool" },
          { id: "hand", label: "Hand Tool" }
        ]
        delegate: Rectangle {
          width: parent.width
          height: 32
          radius: 3
          color: appStudio.activeTool === modelData.id ? "#444444" : "transparent"

          Rectangle {
            id: radioRing
            width: 14
            height: 14
            radius: 7
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            color: appStudio.activeTool === modelData.id ? "#8E5572" : "transparent"
            border.color: appStudio.activeTool === modelData.id ? "#D3A4BC" : "#8A8A8A"
            border.width: 1.5
          }

          Text {
            anchors.left: radioRing.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.label
            color: "#E6E6E6"
            font.pixelSize: 12
          }

          MouseArea {
            anchors.fill: parent
            z: 51
            preventStealing: true
            onClicked: {
              if (modelData.id !== "type") root.typePromptOpen = false; appStudio.activeTool = modelData.id
              root.overflowToolsOpen = false
            }
          }
        }
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    visible: root.gridMenuOpen
    z: 48
    onClicked: root.gridMenuOpen = false
  }

  Rectangle {
    id: gridOptionsPopup
    visible: root.gridMenuOpen
    width: 164
    height: 132
    radius: 3
    color: "#2F2F2F"
    border.color: "#5A5A5A"
    border.width: 1
    anchors.top: topRoomBar.bottom
    anchors.topMargin: 2
    anchors.horizontalCenter: parent.horizontalCenter
    z: 49

    Column {
      anchors.fill: parent
      anchors.margins: 6
      spacing: 4

      Repeater {
        model: [
          { key: "thirds", label: "Rule of Thirds" },
          { key: "golden", label: "Golden Ratio" },
          { key: "field", label: "Field Guide" },
          { key: "overlay", label: "Scene Overlay" }
        ]
        delegate: Rectangle {
          readonly property bool checked:
              modelData.key === "thirds" ? root.optRuleOfThirds :
              modelData.key === "golden" ? root.optGoldenRatio :
              modelData.key === "field" ? root.optFieldGuide :
              root.optSceneOverlay
          width: parent.width
          height: 26
          radius: 2
          color: "transparent"

          Rectangle {
            id: chkBox
            width: 15; height: 15; radius: 2
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            color: parent.checked ? "#B85BA4" : "#222222"
            border.color: parent.checked ? "#C47AB7" : "#666666"
            border.width: 1
            Text {
              anchors.centerIn: parent
              visible: parent.parent.checked
              text: "✓"
              color: "#FFFFFF"
              font.pixelSize: 10
              font.bold: true
            }
          }

          Text {
            anchors.left: chkBox.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.label
            color: "#E6E6E6"
            font.pixelSize: 12
          }

          MouseArea {
            anchors.fill: parent
            z: 51
            preventStealing: true
            onClicked: {
              if (modelData.key === "thirds")
                root.optRuleOfThirds = !root.optRuleOfThirds
              else if (modelData.key === "golden")
                root.optGoldenRatio = !root.optGoldenRatio
              else if (modelData.key === "field")
                root.optFieldGuide = !root.optFieldGuide
              else
                root.optSceneOverlay = !root.optSceneOverlay
            }
          }
        }
      }
    }
  }


  Timer {
    id: importPollTimer
    running: true
    repeat: true
    interval: 600
    onTriggered: {
      const msg = appStudio.pollImportedFile()
      if (msg.length > 0) {
        root.statusBanner = msg
        root.stripRevision += 1
      }
    }
  }

  MouseArea {
    id: typeBackdrop
    anchors.fill: parent
    visible: root.typePromptOpen === true
    z: 74
    onPressed: {
      Qt.callLater(function() {
        typeTextInput.focus = false
        Qt.inputMethod.hide()
        root.typePromptOpen = false
      })
    }
  }

  Connections {
    target: appStudio
    function onActiveToolChanged() {
      if (appStudio.activeTool !== "type") {
        typeTextInput.focus = false
        Qt.inputMethod.hide()
        root.typePromptOpen = false
      }
    }
  }

  Rectangle {
    id: typeToolModal
    visible: root.typePromptOpen === true
    width: Math.min(340, parent.width - 20)
    height: 212
    radius: 6
    color: "#363636"
    border.color: "#8AB4E8"
    border.width: 1
    anchors.centerIn: parent
    z: 76

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent
      anchors.margins: 10
      spacing: 7

      Text {
        text: "Type Tool (Text & .OTF / .TTF Font)"
        color: "#FFFFFF"
        font.pixelSize: 12
        font.bold: true
      }

      TextField {
        id: typeTextInput
        width: parent.width
        height: 36
        color: "#FFFFFF"
        placeholderText: "Type your text here..."
        font.pixelSize: 13
        font.family: appStudio.activeFontFamily
        font.bold: root.typeBold
        font.italic: root.typeItalic
        background: Rectangle {
          radius: 4
          color: "#222222"
          border.color: "#5A5A5A"
          border.width: 1
        }
        onAccepted: placeTextBtn.clicked()
      }

      Row {
        width: parent.width
        spacing: 5

        StudioBtn {
          width: parent.width - 118
          height: 28
          text: "Font: " + appStudio.activeFontFamily
          onClicked: {
            const list = appStudio.loadedFontFamilies
            if (list.length > 0) {
              const cur = list.indexOf(appStudio.activeFontFamily)
              appStudio.activeFontFamily = list[(cur + 1) % list.length]
            }
          }
        }

        StudioBtn {
          width: 113
          height: 28
          active: true
          text: "Load .otf/.ttf"
          onClicked: appStudio.pickFontFile()
        }
      }

      Row {
        width: parent.width
        spacing: 6

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "Size:"
          color: "#DCDCDC"
          font.pixelSize: 11
        }

        TextField {
          id: typeSizeInput
          width: 48
          height: 26
          color: "#FFFFFF"
          font.pixelSize: 11
          horizontalAlignment: Text.AlignHCenter
          inputMethodHints: Qt.ImhDigitsOnly
          text: String(root.typeFontSize)
          onEditingFinished: {
            const v = parseInt(text)
            if (!isNaN(v) && v >= 8)
              root.typeFontSize = Math.min(320, v)
          }
          background: Rectangle {
            radius: 3
            color: "#222222"
            border.color: "#5A5A5A"
            border.width: 1
          }
        }

        StudioBtn {
          height: 26
          active: root.typeBold
          text: "Bold"
          onClicked: root.typeBold = !root.typeBold
        }

        StudioBtn {
          height: 26
          active: root.typeItalic
          text: "Italic"
          onClicked: root.typeItalic = !root.typeItalic
        }
      }

      Item {
        width: parent.width
        height: 30

        StudioBtn {
          anchors.left: parent.left
          height: 28
          text: "Cancel"
          onClicked: {
            Qt.callLater(function() {
              typeTextInput.focus = false
              Qt.inputMethod.hide()
              root.typePromptOpen = false
            })
          }
        }

        StudioBtn {
          id: placeTextBtn
          anchors.right: parent.right
          height: 28
          active: true
          text: "Place Text"
          onClicked: {
            const txtVal = typeTextInput.text
            const parsedSz = parseInt(typeSizeInput.text)
            const sz = (!isNaN(parsedSz) && parsedSz >= 8) ? Math.min(320, parsedSz) : root.typeFontSize
            root.typeFontSize = sz
            Qt.callLater(function() {
              appStudio.placeTextAt(root.typeTargetX, root.typeTargetY,
                                    txtVal,
                                    appStudio.activeFontFamily,
                                    sz,
                                    root.typeBold,
                                    root.typeItalic)
              root.stripRevision += 1
              typeTextInput.focus = false
              Qt.inputMethod.hide()
              root.typePromptOpen = false
            })
          }
        }
      }
    }
  }

  Rectangle {
    id: paintSetPanel
    visible: root.paletteOpen
    width: Math.min(344, parent.width - 16)
    height: 292
    radius: 6
    color: "#363636"
    border.color: "#5A5A5A"
    border.width: 1
    anchors.left: parent.left
    anchors.leftMargin: 8
    anchors.bottom: playbackBar.top
    anchors.bottomMargin: 6
    z: 25



    Row {
      x: 10
      y: 8
      spacing: 4
      Repeater {
        model: ["Color", "Raster", "Texture", "Vector", "Settings"]
        delegate: StudioBtn {
          height: 26
          leftPadding: 8
          rightPadding: 8
          active: index === root.styleTab
          text: modelData
          onClicked: root.styleTab = index
        }
      }
    }

    Text { x: 10; y: 46; text: "R"; color: "#E0E0E0"; font.pixelSize: 12; font.bold: true }
    Slider {
      x: 28; y: 38; width: parent.width - 38; height: 30
      from: 0; to: 1; value: root.mixR
      onMoved: {
        root.mixR = value
        appStudio.brushColor = Qt.rgba(root.mixR, root.mixG, root.mixB, root.brushAlpha)
      }
    }

    Text { x: 10; y: 80; text: "G"; color: "#E0E0E0"; font.pixelSize: 12; font.bold: true }
    Slider {
      x: 28; y: 72; width: parent.width - 38; height: 30
      from: 0; to: 1; value: root.mixG
      onMoved: {
        root.mixG = value
        appStudio.brushColor = Qt.rgba(root.mixR, root.mixG, root.mixB, root.brushAlpha)
      }
    }

    Text { x: 10; y: 114; text: "B"; color: "#E0E0E0"; font.pixelSize: 12; font.bold: true }
    Slider {
      x: 28; y: 106; width: parent.width - 38; height: 30
      from: 0; to: 1; value: root.mixB
      onMoved: {
        root.mixB = value
        appStudio.brushColor = Qt.rgba(root.mixR, root.mixG, root.mixB, root.brushAlpha)
      }
    }

    Text {
      x: 10; y: 148
      text: "A " + Math.round(root.brushAlpha * 255)
      color: "#E0E0E0"
      font.pixelSize: 12
      font.bold: true
    }
    Slider {
      x: 56; y: 140; width: parent.width - 66; height: 30
      from: 0; to: 1; value: root.brushAlpha
      onMoved: {
        root.brushAlpha = value
        appStudio.brushColor = Qt.rgba(root.mixR, root.mixG, root.mixB, root.brushAlpha)
      }
    }

    Flow {
      x: 10
      y: 182
      width: parent.width - 20
      spacing: 6

      Repeater {
        model: root.paletteColors
        delegate: Rectangle {
          width: 34
          height: 34
          radius: 3
          color: modelData
          border.color: appStudio.brushColor.toString() === modelData ? "#8AB4E8" : "#1F1F1F"
          border.width: appStudio.brushColor.toString() === modelData ? 2 : 1
          MouseArea {
            anchors.fill: parent
            z: 51
            preventStealing: true
            onClicked: {
              root.secondaryColor = appStudio.brushColor
              appStudio.brushColor = modelData
              root.mixR = appStudio.brushColor.r
              root.mixG = appStudio.brushColor.g
              root.mixB = appStudio.brushColor.b
            }
          }
        }
      }

      StudioBtn {
        width: 34
        height: 34
        leftPadding: 0
        rightPadding: 0
        text: "+"
        onClicked: {
          const next = root.paletteColors.slice()
          next.push(appStudio.brushColor.toString())
          root.paletteColors = next
        }
      }
    }
  }

  // FPS + current frame hold seconds dialog (opened only by holding FPS button)
  MouseArea {
    id: valueBackdrop
    anchors.fill: parent
    visible: root.valueDialogMode === "fps"
    z: 59
    onClicked: {
      valueInput.focus = false
      holdInput.focus = false
      Qt.inputMethod.hide()
      root.valueDialogMode = ""
    }
  }

  Rectangle {
    id: valueInputBox
    visible: root.valueDialogMode === "fps"
    z: 60
    width: Math.min(268, parent.width - 24)
    height: 168
    radius: 6
    color: "#363636"
    border.color: "#8AB4E8"
    border.width: 1
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: playbackBar.top
    anchors.bottomMargin: 10

    Text {
      x: 12; y: 10
      text: "FPS (1 - 60):"
      color: "#E6E6E6"
      font.pixelSize: 12
      font.bold: true
    }

    TextField {
      id: valueInput
      x: 12; y: 30
      width: parent.width - 24
      height: 34
      color: "#FFFFFF"
      font.pixelSize: 14
      inputMethodHints: Qt.ImhFormattedNumbersOnly
      background: Rectangle {
        radius: 4
        color: "#242424"
        border.color: "#5A5A5A"
        border.width: 1
      }
      onAccepted: applyValueBtn.clicked()
    }

    Text {
      x: 12; y: 72
      text: "Frame " + (appStudio.currentFrame + 1) + " hold (seconds):"
      color: "#E6E6E6"
      font.pixelSize: 12
      font.bold: true
    }

    TextField {
      id: holdInput
      x: 12; y: 92
      width: parent.width - 24
      height: 34
      color: "#FFFFFF"
      font.pixelSize: 14
      inputMethodHints: Qt.ImhFormattedNumbersOnly
      background: Rectangle {
        radius: 4
        color: "#242424"
        border.color: "#5A5A5A"
        border.width: 1
      }
      onAccepted: applyValueBtn.clicked()
    }

    StudioBtn {
      x: 12; y: 134
      height: 26
      text: "Cancel"
      onClicked: {
        valueInput.focus = false
        holdInput.focus = false
        Qt.inputMethod.hide()
        root.valueDialogMode = ""
      }
    }

    StudioBtn {
      id: applyValueBtn
      x: parent.width - width - 12
      y: 134
      height: 26
      active: true
      text: "Set"
      onClicked: {
        const parsedFps = parseFloat(valueInput.text)
        if (!isNaN(parsedFps) && parsedFps > 0)
          appStudio.fps = Math.max(1, Math.min(60, Math.round(parsedFps)))
        const parsedHold = parseFloat(holdInput.text)
        if (!isNaN(parsedHold) && parsedHold > 0)
          root.setHoldFor(appStudio.currentFrame, Math.round(parsedHold * Math.max(1, appStudio.fps)))
        valueInput.focus = false
        holdInput.focus = false
        Qt.inputMethod.hide()
        root.valueDialogMode = ""
      }
    }
  }

  // Tahoma2D Startup dialog (sandbox project, external folder/.tnz chooser, auto-save)
  Rectangle {
    id: startupBackdrop
    anchors.fill: parent
    visible: root.startupOpen
    color: "#B31B1B1B"
    z: 40

    MouseArea { anchors.fill: parent }

    Rectangle {
      width: Math.min(392, parent.width - 16)
      height: Math.min(500, parent.height - 32)
      anchors.centerIn: parent
      radius: 4
      color: "#363636"
      border.color: "#1B1B1B"
      border.width: 2

      Rectangle {
        width: parent.width
        height: 30
        color: "#2B2B2B"
        Text {
          anchors.centerIn: parent
          text: "Tahoma2D Startup"
          color: "#E6E6E6"
          font.pixelSize: 12
          font.bold: true
        }
        StudioBtn {
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: 28
          height: 22
          leftPadding: 4
          rightPadding: 4
          text: "X"
          onClicked: root.startupOpen = false
        }
      }

      Text {
        x: 14; y: 40
        text: "Project: " + appStudio.currentProject
        color: "#F0F0F0"
        font.pixelSize: 14
        font.bold: true
      }

      Row {
        x: 14; y: 70
        spacing: 6
        StudioBtn {
          height: 30
          text: "Open Project..."
          onClicked: appStudio.pickSystemFolder()
        }
        StudioBtn {
          height: 30
          text: "Open .tnz..."
          onClicked: appStudio.pickSystemSceneFile()
        }
        StudioBtn {
          height: 30
          text: "Save Scene"
          onClicked: {
            appStudio.saveScene()
            root.stripRevision += 1
          }
        }
      }

      Row {
        x: 14; y: 110
        spacing: 6
        StudioBtn {
          height: 28
          active: root.startupTab === 0
          text: "Open Existing Scene"
          onClicked: root.startupTab = 0
        }
        StudioBtn {
          height: 28
          active: root.startupTab === 1
          text: "Create a New Scene"
          onClicked: root.startupTab = 1
        }
      }

      Rectangle {
        x: 14; y: 146
        width: parent.width - 28
        height: parent.height - 194
        color: "#2B2B2B"
        border.color: "#4D4D4D"
        border.width: 1

        Flickable {
          visible: root.startupTab === 0
          anchors.fill: parent
          anchors.margins: 10
          contentHeight: existingCol.implicitHeight
          clip: true

          Column {
            id: existingCol
            width: parent.width
            spacing: 8
            Repeater {
              model: (root.stripRevision >= 0 ? appStudio.recentSceneFiles() : [])
              delegate: StudioBtn {
                width: parent.width
                height: 36
                text: (String(modelData).split("/").pop().replace(".tnz", "") + " [sandbox]")
                onClicked: {
                  appStudio.openProjectScene(modelData)
                  root.stripRevision += 1
                  root.startupOpen = false
                }
              }
            }
          }
        }

        Column {
          visible: root.startupTab === 1
          anchors.fill: parent
          anchors.margins: 12
          spacing: 8

          Text {
            text: (String(modelData).split("/").pop().replace(".tnz", "") + " [sandbox]")
            color: "#DCDCDC"
            font.pixelSize: 12
          }
          TextField {
            id: newSceneNameField
            width: parent.width
            height: 34
            text: (String(modelData).split("/").pop().replace(".tnz", "") + " [sandbox]")
            color: "#FFFFFF"
            background: Rectangle {
              radius: 3
              color: "#202020"
              border.color: "#5A5A5A"
              border.width: 1
            }
          }
          StudioBtn {
            width: parent.width
            height: 36
            active: true
            text: "Create Scene"
            onClicked: {
              appStudio.createNewScene(newSceneNameField.text, appStudio.fps)
              root.stripRevision += 1
              root.startupOpen = false
            }
          }
        }
      }
    }
  }


  Rectangle {
    id: cameraSettingsModal
    visible: root.cameraSettingsOpen === true
    width: Math.min(340, parent.width - 20)
    height: 196
    radius: 4
    color: "#363636"
    border.color: "#1B1B1B"
    border.width: 1
    anchors.centerIn: parent
    z: 200

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent
      spacing: 0

      Rectangle {
        width: parent.width
        height: 28
        color: "#2C2C2C"
        Text {
          anchors.centerIn: parent
          text: "Current Camera Settings"
          color: "#FFFFFF"
          font.pixelSize: 12
          font.bold: true
        }
        StudioBtn {
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 22
          text: "X"
          onClicked: root.cameraSettingsOpen = false
        }
      }

      Column {
        width: parent.width
        padding: 10
        spacing: 7

        Row {
          spacing: 6
          Text { anchors.verticalCenter: parent.verticalCenter; text: "Name:"; color: "#E0E0E0"; font.pixelSize: 11 }
          TextField {
            width: 248; height: 26; color: "#FFFFFF"; font.pixelSize: 11
            text: root.camName
            onTextChanged: root.camName = text
            background: Rectangle { radius: 2; color: "#232323"; border.color: "#B85BA4"; border.width: 1 }
          }
        }

        Row {
          spacing: 6
          Text { anchors.verticalCenter: parent.verticalCenter; text: "Pixels"; color: "#E0E0E0"; font.pixelSize: 11 }
          TextField {
            width: 96; height: 26; color: "#FFFFFF"; font.pixelSize: 11
            inputMethodHints: Qt.ImhDigitsOnly
            text: root.camWidthPx + " px"
            onEditingFinished: {
              const v = parseInt(text)
              if (!isNaN(v) && v >= 64) root.camWidthPx = v
            }
            background: Rectangle { radius: 2; color: "#232323"; border.color: "#555555"; border.width: 1 }
          }
          Text { anchors.verticalCenter: parent.verticalCenter; text: "x"; color: "#E0E0E0"; font.pixelSize: 11 }
          TextField {
            width: 96; height: 26; color: "#FFFFFF"; font.pixelSize: 11
            inputMethodHints: Qt.ImhDigitsOnly
            text: root.camHeightPx + " px"
            onEditingFinished: {
              const v = parseInt(text)
              if (!isNaN(v) && v >= 64) root.camHeightPx = v
            }
            background: Rectangle { radius: 2; color: "#232323"; border.color: "#555555"; border.width: 1 }
          }
        }

        StudioBtn {
          width: parent.width - 20
          height: 24
          text: "Use Current Level Settings"
          onClicked: {
            root.camWidthPx = 1280
            root.camHeightPx = 720
            root.cameraSettingsOpen = false
          }
        }

        StudioBtn {
          width: parent.width - 20
          height: 24
          text: "Use Scene Overlay Settings"
          onClicked: {
            root.optSceneOverlay = true
            root.cameraSettingsOpen = false
          }
        }

        Row {
          spacing: 6
          StudioBtn { width: 196; height: 24; text: "<custom>  ▾" }
          StudioBtn { height: 24; text: "Add"; onClicked: root.cameraSettingsOpen = false }
          StudioBtn { height: 24; text: "Remove"; onClicked: root.cameraSettingsOpen = false }
        }
      }
    }
  }




  Rectangle {
    id: sceneSettingsModal
    visible: root.sceneSettingsOpen === true
    width: Math.min(480, parent.width - 16)
    height: Math.min(360, parent.height - 20)
    radius: 4
    color: "#363636"
    border.color: "#1B1B1B"
    border.width: 1
    anchors.centerIn: parent
    z: 200
    clip: true

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent

      Rectangle {
        width: parent.width
        height: 28
        color: "#2C2C2C"
        Text {
          anchors.centerIn: parent
          text: "Scene Settings"
          color: "#FFFFFF"
          font.pixelSize: 12
          font.bold: true
        }
        StudioBtn {
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 22
          text: "X"
          onClicked: root.sceneSettingsOpen = false
        }
      }

      Flickable {
        width: parent.width
        height: parent.height - 28
        contentHeight: sceneFormCol.implicitHeight + 18
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
          id: sceneFormCol
          x: 12
          y: 10
          width: parent.width - 24
          spacing: 8

          Row {
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Frame Rate:"; color: "#E0E0E0"; font.pixelSize: 11 }
            TextField {
              width: 72; height: 24; color: "#FFFFFF"; font.pixelSize: 11
              inputMethodHints: Qt.ImhDigitsOnly
              text: String(appStudio.fps)
              onEditingFinished: {
                const v = parseInt(text)
                if (!isNaN(v) && v >= 1 && v <= 120) appStudio.fps = v
              }
              background: Rectangle { radius: 2; color: "#232323"; border.color: "#B85BA4"; border.width: 1 }
            }
          }

          Row {
            width: parent.width
            spacing: 6
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Camera BG Color:"; color: "#E0E0E0"; font.pixelSize: 11 }
            Rectangle {
              width: 28; height: 28; radius: 2
              color: Qt.rgba(root.bgR / 255.0, root.bgG / 255.0, root.bgB / 255.0, Math.max(0.2, root.bgA / 255.0))
              border.color: "#777777"; border.width: 1
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "R:" + root.bgR; color: "#DCDCDC"; font.pixelSize: 10 }
            Slider { width: 46; height: 20; from: 0; to: 255; value: root.bgR; onMoved: root.bgR = Math.round(value) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "G:" + root.bgG; color: "#DCDCDC"; font.pixelSize: 10 }
            Slider { width: 46; height: 20; from: 0; to: 255; value: root.bgG; onMoved: root.bgG = Math.round(value) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "B:" + root.bgB; color: "#DCDCDC"; font.pixelSize: 10 }
            Slider { width: 46; height: 20; from: 0; to: 255; value: root.bgB; onMoved: root.bgB = Math.round(value) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "A:" + root.bgA; color: "#DCDCDC"; font.pixelSize: 10 }
            Slider { width: 46; height: 20; from: 0; to: 255; value: root.bgA; onMoved: root.bgA = Math.round(value) }
          }

          Row {
            spacing: 10
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Field Guide Size:"; color: "#E0E0E0"; font.pixelSize: 11 }
            TextField {
              width: 48; height: 24; color: "#FFFFFF"; font.pixelSize: 11
              inputMethodHints: Qt.ImhDigitsOnly
              text: String(root.fieldGuideSz)
              onEditingFinished: {
                const v = parseInt(text)
                if (!isNaN(v) && v >= 1) root.fieldGuideSz = v
              }
              background: Rectangle { radius: 2; color: "#232323"; border.color: "#555555"; border.width: 1 }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "A/R: " + (root.camWidthPx / Math.max(1, root.camHeightPx)).toFixed(5); color: "#DCDCDC"; font.pixelSize: 11 }
          }

          Row {
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Image Subsampling:"; color: "#E0E0E0"; font.pixelSize: 11 }
            TextField {
              width: 42; height: 24; color: "#FFFFFF"; font.pixelSize: 11
              inputMethodHints: Qt.ImhDigitsOnly
              text: String(root.imgSubsample)
              onEditingFinished: { const v = parseInt(text); if (!isNaN(v) && v >= 1) root.imgSubsample = v }
              background: Rectangle { radius: 2; color: "#232323"; border.color: "#555555"; border.width: 1 }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "TLV Subsampling:"; color: "#E0E0E0"; font.pixelSize: 11 }
            TextField {
              width: 42; height: 24; color: "#FFFFFF"; font.pixelSize: 11
              inputMethodHints: Qt.ImhDigitsOnly
              text: String(root.tlvSubsample)
              onEditingFinished: { const v = parseInt(text); if (!isNaN(v) && v >= 1) root.tlvSubsample = v }
              background: Rectangle { radius: 2; color: "#232323"; border.color: "#555555"; border.width: 1 }
            }
          }

          Row {
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Marker Interval:"; color: "#E0E0E0"; font.pixelSize: 11 }
            TextField {
              width: 42; height: 24; color: "#FFFFFF"; font.pixelSize: 11
              inputMethodHints: Qt.ImhDigitsOnly
              text: String(root.markerInterval)
              onEditingFinished: { const v = parseInt(text); if (!isNaN(v) && v >= 1) root.markerInterval = v }
              background: Rectangle { radius: 2; color: "#232323"; border.color: "#555555"; border.width: 1 }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Start Frame:"; color: "#E0E0E0"; font.pixelSize: 11 }
            TextField {
              width: 42; height: 24; color: "#FFFFFF"; font.pixelSize: 11
              inputMethodHints: Qt.ImhDigitsOnly
              text: String(root.startFrameNum)
              onEditingFinished: { const v = parseInt(text); if (!isNaN(v) && v >= 1) root.startFrameNum = v }
              background: Rectangle { radius: 2; color: "#232323"; border.color: "#555555"; border.width: 1 }
            }
          }

          Row {
            width: parent.width
            spacing: 6
            StudioBtn {
              width: Math.max(150, parent.width - 150)
              height: 24
              active: root.colFilterEnabled
              text: (root.colFilterEnabled ? "✓ " : "") + "Enable Column Color Filter"
              onClicked: root.colFilterEnabled = !root.colFilterEnabled
            }
            StudioBtn { width: 142; height: 24; text: "Edit Column Color Filters" }
          }

          Row {
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Cell Marks:"; color: "#E0E0E0"; font.pixelSize: 11 }
            StudioBtn { height: 24; text: "Edit Cell Marks" }
          }

          Row {
            width: parent.width
            spacing: 6
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Overlay Image:"; color: "#E0E0E0"; font.pixelSize: 11 }
            TextField {
              width: Math.max(100, parent.width - 138); height: 24; color: "#FFFFFF"; font.pixelSize: 11
              text: root.overlayImagePath
              onTextChanged: root.overlayImagePath = text
              background: Rectangle { radius: 2; color: "#232323"; border.color: "#555555"; border.width: 1 }
            }
            StudioBtn {
              width: 34; height: 24; text: "..."
              onClicked: appStudio.pickSystemSceneFile()
            }
          }

          Row {
            spacing: 6
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Overlay Opacity: " + root.overlayOpacityVal; color: "#E0E0E0"; font.pixelSize: 11 }
            Slider {
              width: 130; height: 22; from: 0; to: 100; value: root.overlayOpacityVal
              onMoved: root.overlayOpacityVal = Math.round(value)
            }
          }
        }
      }
    }
  }





  Rectangle {
    id: saveSceneAsModal
    visible: root.saveAsModalOpen === true
    width: Math.min(320, parent.width - 24)
    height: 122
    radius: 4
    color: "#363636"
    border.color: "#1B1B1B"
    border.width: 1
    anchors.centerIn: parent
    z: 205

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent

      Rectangle {
        width: parent.width
        height: 26
        color: "#2C2C2C"
        Text {
          anchors.centerIn: parent
          text: "Save Scene As"
          color: "#FFFFFF"
          font.pixelSize: 12
          font.bold: true
        }
        StudioBtn {
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 20
          text: "X"
          onClicked: root.saveAsModalOpen = false
        }
      }

      Column {
        width: parent.width
        padding: 10
        spacing: 8

        TextField {
          id: saveAsNameInput
          width: parent.width - 20
          height: 30
          color: "#FFFFFF"
          placeholderText: "Scene name (e.g. shot01)"
          text: "untitled1"
          font.pixelSize: 12
          background: Rectangle {
            radius: 2
            color: "#222222"
            border.color: "#B85BA4"
            border.width: 1
          }
        }

        Item {
          width: parent.width - 20
          height: 26
          StudioBtn {
            anchors.left: parent.left
            height: 24
            text: "Cancel"
            onClicked: root.saveAsModalOpen = false
          }
          StudioBtn {
            anchors.right: parent.right
            height: 24
            active: true
            text: "Save"
            onClicked: {
              const saved = appStudio.saveSceneNamed(saveAsNameInput.text)
              root.statusBanner = "Saved: " + saved.split("/").pop()
              root.saveAsModalOpen = false
            }
          }
        }
      }
    }
  }




  Rectangle {
    id: runScriptModal
    visible: root.runScriptModalOpen === true
    width: Math.min(620, parent.width - 14)
    height: Math.min(400, parent.height - 18)
    radius: 4
    color: "#363636"
    border.color: "#1B1B1B"
    border.width: 1
    anchors.centerIn: parent
    z: 200
    clip: true

    readonly property var libraryDirs: [
      "brush tips",
      "camera calibration",
      "clapperboards",
      "custom panel templates",
      "custom styles",
      "mypaint brushes",
      "particles",
      "shaders",
      "textures",
      "vector brushes",
      "xsheetpdfpresets"
    ]

    function navigateTo(folderName) {
      root.scriptFolder = folderName
      const next = root.scriptHistory.slice(0, root.scriptHistoryIdx + 1)
      next.push(folderName)
      root.scriptHistory = next
      root.scriptHistoryIdx = next.length - 1
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent

      Rectangle {
        width: parent.width
        height: 26
        color: "#2C2C2C"
        Text {
          anchors.centerIn: parent
          text: "Run script"
          color: "#FFFFFF"
          font.pixelSize: 12
          font.bold: true
        }
        StudioBtn {
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 20
          text: "X"
          onClicked: root.runScriptModalOpen = false
        }
      }

      Rectangle {
        width: parent.width
        height: 28
        color: "#323232"
        Row {
          x: 6
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4
          StudioBtn {
            height: 22
            text: "Back"
            onClicked: {
              if (root.scriptHistoryIdx > 0) {
                root.scriptHistoryIdx -= 1
                root.scriptFolder = root.scriptHistory[root.scriptHistoryIdx]
              }
            }
          }
          StudioBtn {
            height: 22
            text: "Forward"
            onClicked: {
              if (root.scriptHistoryIdx + 1 < root.scriptHistory.length) {
                root.scriptHistoryIdx += 1
                root.scriptFolder = root.scriptHistory[root.scriptHistoryIdx]
              }
            }
          }
          StudioBtn {
            height: 22
            text: "Up"
            onClicked: runScriptModal.navigateTo("Library")
          }
          StudioBtn {
            height: 22
            text: "New"
            onClicked: root.scriptFileName = "script.toonzscript"
          }
          StudioBtn {
            height: 22
            active: !root.scriptListView
            text: "Icon"
            onClicked: root.scriptListView = false
          }
          StudioBtn {
            height: 22
            active: root.scriptListView
            text: "List"
            onClicked: root.scriptListView = true
          }
          StudioBtn {
            height: 22
            text: "Export File List"
            onClicked: {
              appStudio.exportFormat("scene", root.frameHolds)
              root.statusBanner = "Exported file list"
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 24
        color: "#292929"
        Row {
          x: 6
          width: parent.width - 12
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6
          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Folder:"
            color: "#D0D0D0"
            font.pixelSize: 11
          }
          Rectangle {
            width: Math.max(120, parent.width - 52)
            height: 18
            color: "#222222"
            border.color: "#4A4A4A"
            border.width: 1
            Text {
              x: 6
              width: parent.width - 12
              elide: Text.ElideMiddle
              anchors.verticalCenter: parent.verticalCenter
              text: "/Android/data/io.github.nickstupendous.tahoma2dmobile/files/" + root.scriptFolder
              color: "#E6E6E6"
              font.pixelSize: 10
            }
          }
        }
      }

      Row {
        width: parent.width
        height: Math.max(100, parent.height - 140)

        Flickable {
          width: Math.min(185, Math.floor(parent.width * 0.34))
          height: parent.height
          contentHeight: treeCol.implicitHeight + 8
          boundsBehavior: Flickable.StopAtBounds
          clip: true

          Column {
            id: treeCol
            width: parent.width
            spacing: 1
            Repeater {
              model: [
                "Library",
                "  brush tips",
                "  camera calibration",
                "  clapperboards",
                "  custom panel templates",
                "  custom styles",
                "  mypaint brushes",
                "  particles",
                "  shaders",
                "  textures",
                "  vector brushes",
                "  xsheetpdfpresets",
                "Fx Macros",
                "Fx Plugins",
                "Studio Palettes",
                "Favorites",
                "History",
                "Projects",
                "sandbox"
              ]
              delegate: Rectangle {
                readonly property string cleanName: modelData.trim()
                width: parent.width
                height: 21
                color: root.scriptFolder === cleanName ? "#B85BA4" : "#2D2D2D"
                Text {
                  x: 8
                  width: parent.width - 12
                  elide: Text.ElideRight
                  anchors.verticalCenter: parent.verticalCenter
                  text: modelData
                  color: "#E8E8E8"
                  font.pixelSize: 10
                }
                MouseArea {
                  anchors.fill: parent
                  onClicked: runScriptModal.navigateTo(parent.cleanName)
                }
              }
            }
          }
        }

        Rectangle {
          width: parent.width - Math.min(185, Math.floor(parent.width * 0.34))
          height: parent.height
          color: "#242424"
          border.color: "#4A4A4A"
          border.width: 1
          clip: true

          Column {
            anchors.fill: parent

            Rectangle {
              width: parent.width
              height: 20
              color: "#333333"
              Text {
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                text: "Name                          Type     Frames   Size"
                color: "#DCDCDC"
                font.pixelSize: 10
              }
            }

            Flickable {
              width: parent.width
              height: parent.height - 20
              contentHeight: dirListCol.implicitHeight + 6
              boundsBehavior: Flickable.StopAtBounds
              clip: true

              Column {
                id: dirListCol
                width: parent.width
                spacing: 1
                Repeater {
                  model: [".."].concat(runScriptModal.libraryDirs)
                  delegate: Rectangle {
                    width: parent.width
                    height: 20
                    color: root.scriptFileName === modelData ? "#B85BA4" : "transparent"
                    Text {
                      x: 6
                      width: parent.width * 0.56
                      elide: Text.ElideRight
                      anchors.verticalCenter: parent.verticalCenter
                      text: modelData
                      color: "#8AB4E8"
                      font.pixelSize: 10
                    }
                    Text {
                      x: parent.width * 0.60
                      anchors.verticalCenter: parent.verticalCenter
                      text: "<DIR>"
                      color: "#8AB4E8"
                      font.pixelSize: 10
                    }
                    MouseArea {
                      anchors.fill: parent
                      onClicked: {
                        if (modelData === "..")
                          runScriptModal.navigateTo("Library")
                        else {
                          root.scriptFileName = modelData
                          runScriptModal.navigateTo(modelData)
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 62
        color: "#323232"

        Column {
          anchors.fill: parent
          anchors.margins: 6
          spacing: 5

          Row {
            width: parent.width
            spacing: 6
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "File name:"
              color: "#E0E0E0"
              font.pixelSize: 11
            }
            TextField {
              width: Math.max(120, parent.width - 68)
              height: 22
              color: "#FFFFFF"
              font.pixelSize: 11
              text: root.scriptFileName
              onTextChanged: root.scriptFileName = text
              background: Rectangle {
                radius: 2
                color: "#222222"
                border.color: "#555555"
                border.width: 1
              }
            }
          }

          Item {
            width: parent.width
            height: 24
            Row {
              anchors.right: parent.right
              spacing: 8
              StudioBtn {
                width: 68
                height: 22
                text: "OK"
                onClicked: {
                  root.runScriptModalOpen = false
                  if (root.scriptFileName.trim().length === 0)
                    appStudio.pickSystemSceneFile()
                  else
                    root.statusBanner = appStudio.runToonzScript(root.scriptFileName)
                }
              }
              StudioBtn {
                width: 68
                height: 22
                text: "Cancel"
                onClicked: root.runScriptModalOpen = false
              }
            }
          }
        }
      }
    }
  }




  Rectangle {
    id: preferencesModal
    visible: root.preferencesModalOpen === true
    width: Math.min(360, parent.width - 20)
    height: 230
    radius: 4
    color: "#363636"
    border.color: "#1B1B1B"
    border.width: 1
    anchors.centerIn: parent
    z: 210

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent
      Rectangle {
        width: parent.width
        height: 28
        color: "#2C2C2C"
        Text {
          anchors.centerIn: parent
          text: "Preferences"
          color: "#FFFFFF"
          font.pixelSize: 12
          font.bold: true
        }
        StudioBtn {
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 20
          text: "X"
          onClicked: root.preferencesModalOpen = false
        }
      }
      Column {
        width: parent.width
        padding: 12
        spacing: 8
        Text { text: "Storage: /Android/data/io.github.nickstupendous.tahoma2dmobile/files"; width: parent.width - 24; elide: Text.ElideMiddle; color: "#DCDCDC"; font.pixelSize: 10 }
        StudioBtn {
          height: 26
          active: appStudio.onionPrevEnabled
          text: (appStudio.onionPrevEnabled ? "✓ " : "") + "Onion Skin Previous Frame"
          onClicked: appStudio.onionPrevEnabled = !appStudio.onionPrevEnabled
        }
        StudioBtn {
          height: 26
          active: appStudio.onionNextEnabled
          text: (appStudio.onionNextEnabled ? "✓ " : "") + "Onion Skin Next Frame"
          onClicked: appStudio.onionNextEnabled = !appStudio.onionNextEnabled
        }
        StudioBtn {
          height: 26
          text: "Always Allow Mic / Camera / Files (App Settings)"
          onClicked: {
            appStudio.requestRuntimePermissions()
            appStudio.openPermissionSettings()
          }
        }
      }
    }
  }



  Rectangle {
    id: shortcutsModal
    visible: root.shortcutsModalOpen === true
    width: Math.min(360, parent.width - 20)
    height: 230
    radius: 4
    color: "#363636"
    border.color: "#1B1B1B"
    border.width: 1
    anchors.centerIn: parent
    z: 210

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent
      Rectangle {
        width: parent.width
        height: 28
        color: "#2C2C2C"
        Text {
          anchors.centerIn: parent
          text: "Configure Shortcuts (Touch Controls)"
          color: "#FFFFFF"
          font.pixelSize: 12
          font.bold: true
        }
        StudioBtn {
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 20
          text: "X"
          onClicked: root.shortcutsModalOpen = false
        }
      }
      Column {
        width: parent.width
        padding: 12
        spacing: 6
        Text { text: "• 1 finger drag: Paint / Erase / Move Text or PNG"; color: "#E6E6E6"; font.pixelSize: 11 }
        Text { text: "• 2 finger pinch: Zoom canvas (25%–800%) or scale Type"; color: "#E6E6E6"; font.pixelSize: 11 }
        Text { text: "• 2 finger slide: Pan viewer across sheet"; color: "#E6E6E6"; font.pixelSize: 11 }
        Text { text: "• Tap column letter (A–Z, 1+): Advance active level"; color: "#E6E6E6"; font.pixelSize: 11 }
        Text { text: "• Tap red / green timeline dots: Toggle Onion Skin"; color: "#E6E6E6"; font.pixelSize: 11 }
      }
    }
  }




  Item {
    id: topMenuOverlay
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.top: parent.top
    anchors.topMargin: 28
    visible: root.openMenu !== ""
    z: 9999

    readonly property var menuCatalog: ({
      "file": [
        { label: "New Scene", sub: false },
        { label: "Load Scene...", sub: false },
        { label: "Save All", sub: false },
        { label: "Other Save Options", sub: true },
        { label: "Open Recent Scene File", sub: true },
        { label: "Revert Scene", sub: false },
        { label: "Load Folder...", sub: false },
        { label: "Load As Sub-Scene...", sub: false },
        { label: "Convert File...", sub: false },
        { label: "Load Color Model...", sub: false },
        { label: "Project Management", sub: true },
        { label: "Import", sub: true },
        { label: "Export", sub: true },
        { label: "Print Xsheet", sub: false },
        { label: "Print Current Frame", sub: false },
        { label: "Script", sub: true },
        { label: "Preferences...", sub: false },
        { label: "Configure Shortcuts...", sub: false },
        { label: "Clear Cache Folder", sub: false },
        { label: "Quit", sub: false }
      ],
      "edit": [
        { label: "Undo", sub: false },
        { label: "Redo", sub: false },
        { label: "Cut", sub: false },
        { label: "Copy", sub: false },
        { label: "Paste Insert", sub: false },
        { label: "Paste Insert Below/Before", sub: false },
        { label: "Paste Into", sub: false },
        { label: "Paste as a Copy", sub: false },
        { label: "Insert", sub: false },
        { label: "Insert Below/Before", sub: false },
        { label: "Delete", sub: false },
        { label: "Remove Cells", sub: false },
        { label: "Clear Frames", sub: false },
        { label: "Select All", sub: false },
        { label: "Invert Selection", sub: false },
        { label: "Group", sub: true },
        { label: "Arrange", sub: true }
      ],
      "scene": [
        { label: "Scene Settings...", sub: false },
        { label: "Camera Settings...", sub: false },
        { label: "Open Sub-Scene", sub: false },
        { label: "Close Sub-Scene", sub: false },
        { label: "Save Sub-Scene As...", sub: false },
        { label: "Collapse", sub: false },
        { label: "Resequence", sub: false },
        { label: "Clone Sub-Scene", sub: false },
        { label: "Explode Sub-Scene", sub: false },
        { label: "Toggle Edit In Place", sub: false },
        { label: "Apply Match Lines...", sub: false },
        { label: "Merge Tlv Levels...", sub: false },
        { label: "Merge Levels", sub: false },
        { label: "Delete Match Lines", sub: false },
        { label: "New Output", sub: false },
        { label: "Insert Frame", sub: false },
        { label: "Remove Frame", sub: false },
        { label: "Insert Multiple Keys", sub: false },
        { label: "Remove Multiple Keys", sub: false },
        { label: "Set Multiple Stop Frames", sub: false },
        { label: "Remove Multiple Stop Frames", sub: false },
        { label: "Apply Lip Sync to Column", sub: false },
        { label: "Remove Empty Columns", sub: false },
        { label: "Convert to use Implicit Holds", sub: false },
        { label: "Convert to use Explicit Holds", sub: false }
      ],
      "level": [
        { label: "New", sub: true },
        { label: "Load Level...", sub: false },
        { label: "Save Level", sub: false },
        { label: "Save Level As...", sub: false },
        { label: "Save All Levels", sub: false },
        { label: "Open Recent Level File", sub: true },
        { label: "Export Level", sub: false },
        { label: "Add Frames...", sub: false },
        { label: "Renumber...", sub: false },
        { label: "Replace Level...", sub: false },
        { label: "Revert to Cleaned Up", sub: false },
        { label: "Reload", sub: false },
        { label: "Tracking...", sub: false },
        { label: "Adjust", sub: true },
        { label: "Optimize", sub: true },
        { label: "Convert", sub: true },
        { label: "Expose in Scene", sub: false },
        { label: "Display in Level Strip", sub: false },
        { label: "Canvas Size...", sub: false },
        { label: "Level Settings...", sub: false },
        { label: "Camera Settings...", sub: false },
        { label: "Info...", sub: false },
        { label: "Replace Parent Directory...", sub: false },
        { label: "Remove All Unused Levels", sub: false }
      ],
      "cells": [
        { label: "Reverse", sub: false },
        { label: "Swing", sub: false },
        { label: "Random", sub: false },
        { label: "Autoexpose", sub: false },
        { label: "Repeat...", sub: false },
        { label: "Reframe", sub: true },
        { label: "Step", sub: true },
        { label: "Each", sub: true },
        { label: "Roll Up", sub: false },
        { label: "Roll Down", sub: false },
        { label: "Time Stretch...", sub: false },
        { label: "Auto Input Cell Number...", sub: false },
        { label: "Loop Frames", sub: false },
        { label: "Remove Frame Loop", sub: false },
        { label: "Drawing Substitution", sub: true },
        { label: "Inbetween", sub: true },
        { label: "Autorenumber", sub: false },
        { label: "Create Blank Drawing", sub: false },
        { label: "Duplicate Drawing", sub: false },
        { label: "Stop Frame Hold", sub: false },
        { label: "Merge", sub: false },
        { label: "Clone Cells", sub: false },
        { label: "Fill In Empty Cells", sub: false }
      ],
      "play": [
        { label: "Play", sub: false },
        { label: "Pause", sub: false },
        { label: "Loop", sub: false },
        { label: "Ping Pong", sub: false },
        { label: "Inbetween Flip", sub: false },
        { label: "First Frame", sub: false },
        { label: "Last Frame", sub: false },
        { label: "Previous Frame", sub: false },
        { label: "Next Frame", sub: false },
        { label: "Previous Step", sub: false },
        { label: "Next Step", sub: false },
        { label: "Previous Drawing", sub: false },
        { label: "Next Drawing", sub: false },
        { label: "Previous Key", sub: false },
        { label: "Next Key", sub: false },
        { label: "Link Flipbooks", sub: false }
      ],
      "render": [
        { label: "Preview Settings...", sub: false },
        { label: "Preview", sub: false },
        { label: "Save Previewed Frames", sub: false },
        { label: "Output Settings...", sub: false },
        { label: "Render", sub: false },
        { label: "Save and Render", sub: false },
        { label: "Fast Render to MP4", sub: false }
      ],
      "cleanup": [
        { label: "Cleanup Settings...", sub: false },
        { label: "Preview Cleanup", sub: false },
        { label: "Camera Test", sub: false },
        { label: "Cleanup", sub: false }
      ],
      "view": [
        { label: "Table", sub: false },
        { label: "Camera Box", sub: false },
        { label: "Camera BG Color", sub: false },
        { label: "Raster Bounding Box", sub: false },
        { label: "Symmetry Guide", sub: false },
        { label: "Perspective Grids", sub: false },
        { label: "Safe Area", sub: false },
        { label: "Grids and Overlays", sub: false },
        { label: "Ruler", sub: false },
        { label: "Guide", sub: false },
        { label: "Transparency Check", sub: false },
        { label: "Ink Check", sub: false },
        { label: "Ink#1 Check", sub: false },
        { label: "Paint Check", sub: false },
        { label: "Inks Only", sub: false },
        { label: "Black BG Check", sub: false },
        { label: "Fill Check", sub: false },
        { label: "Gap Check", sub: false },
        { label: "Light Table", sub: false },
        { label: "Shift and Trace", sub: false },
        { label: "Show Shift Origin", sub: false },
        { label: "Edit Shift", sub: false },
        { label: "No Shift", sub: false },
        { label: "Reset Shift", sub: false },
        { label: "Current Drawing On Top", sub: false },
        { label: "Vector Guided Tweening", sub: false },
        { label: "Visualize Vector As Raster", sub: false },
        { label: "Show Status Bar", sub: false },
        { label: "Toggle Transparency", sub: false },
        { label: "Toggle Maximize Panel", sub: false },
        { label: "Toggle Main Window's Full Screen Mode", sub: false }
      ],
      "panels": [
        { label: "Command Bar", sub: false },
        { label: "Toolbar", sub: false },
        { label: "Tool Option Bar", sub: false },
        { label: "Style Editor", sub: false },
        { label: "Palette", sub: false },
        { label: "Studio Palette", sub: false },
        { label: "Color Model", sub: false },
        { label: "ComboViewer", sub: false },
        { label: "Viewer", sub: false },
        { label: "Flipbook", sub: false },
        { label: "Xsheet", sub: false },
        { label: "Timeline", sub: false },
        { label: "Function Editor", sub: false },
        { label: "Schematic", sub: false },
        { label: "FX Browser", sub: false },
        { label: "FX Editor", sub: false },
        { label: "Level Strip", sub: false },
        { label: "Locator", sub: false },
        { label: "File Browser", sub: false },
        { label: "Preproduction Board", sub: false },
        { label: "Scene Cast", sub: false },
        { label: "Cleanup Settings", sub: false },
        { label: "Tasks", sub: false },
        { label: "Batch Servers", sub: false },
        { label: "Message Center", sub: false },
        { label: "History", sub: false },
        { label: "Record Audio", sub: false },
        { label: "Stop Motion Controls", sub: false },
        { label: "Motion Paths", sub: false },
        { label: "Startup Popup...", sub: false },
        { label: "Guided Tweening Controls", sub: false },
        { label: "Align and Distribute Panel", sub: false },
        { label: "Custom Panels", sub: true }
      ],
      "help": [
        { label: "Online Manual...", sub: false },
        { label: "Tips...", sub: false },
        { label: "What's New...", sub: false },
        { label: "Community Forum...", sub: false },
        { label: "Troubleshoot", sub: true },
        { label: "Open Reports Folder...", sub: false },
        { label: "Report a Bug...", sub: false },
        { label: "About Tahoma2D...", sub: false }
      ]
    })

    function subItemsFor(subName) {
      if (subName === "Other Save Options")
        return ["Save Scene", "Save Scene As...", "Save Scene Version..."]
      if (subName === "Open Recent Scene File") {
        const saved = appStudio.recentSceneFiles()
        const out = []
        for (let i = 0; i < saved.length; ++i)
          out.push((i + 1) + ". " + saved[i].split("/").pop() + "|" + saved[i])
        out.push("Clear Recent Scene File List")
        return out
      }
      if (subName === "Project Management") {
        const projs = appStudio.recentProjects()
        const out = ["New Project...", "Load Project..."]
        for (let i = 0; i < projs.length; ++i)
          out.push("Open Recent Project: " + (i + 1) + ". " + projs[i])
        out.push("Clear Recent Project List")
        out.push("Project Settings...")
        out.push("Save Default Settings")
        return out
      }
      if (subName === "Import")
        return ["Import Toonz Lip Sync File...", "Import Open Cel Animation (OCA)"]
      if (subName === "Export")
        return [
          "Export Current Scene",
          "Export Soundtrack",
          "Export Exchange Digital Time Sheet (XDTS)",
          "Export Open Cel Animation (OCA)",
          "Export Xsheet to PDF",
          "Export Stop Motion Image Sequence",
          "Export TVPaint JSON File",
          "Export Camera Track",
          "Export Animated GIF"
        ]
      if (subName === "Script")
        return ["Run Script..."]
      if (subName === "Group")
        return ["Group", "Ungroup", "Enter Group", "Exit Group"]
      if (subName === "Arrange")
        return ["Move to Front", "Move Forward One", "Move Back One", "Move to Back"]
      if (subName === "New")
        return ["New Level...", "New Raster Level", "New Smart Raster Level",
                "New Vector Level", "New Note Level", "New Folder"]
      if (subName === "Open Recent Level File") {
        const files = appStudio.recentLevelFiles()
        const out = []
        for (let i = 0; i < files.length; ++i)
          out.push((i + 1) + ". " + files[i].split("/").pop() + "|" + files[i])
        out.push("Clear Recent Level File List")
        return out
      }
      if (subName === "Adjust")
        return ["Brightness and Contrast...", "Adjust Levels...", "Adjust Thickness...",
                "Antialias...", "Binarize...", "Color Fade..."]
      if (subName === "Optimize")
        return ["Remove Vector Overflow", "Replace Vectors with Simplified Vectors"]
      if (subName === "Convert")
        return ["Convert to Vectors...", "Vectors to Smart Raster"]
      if (subName === "Reframe")
        return ["Reframe on 1's", "Reframe on 2's", "Reframe on 3's",
                "Reframe on 4's", "Reframe with Empty Inbetweens..."]
      if (subName === "Step")
        return ["Increase Step", "Decrease Step", "Reset Step", "Step 2", "Step 3", "Step 4"]
      if (subName === "Each")
        return ["Each 2", "Each 3", "Each 4"]
      if (subName === "Drawing Substitution")
        return [
          "Drawing Substitution Forward",
          "Drawing Substitution Backward",
          "Similar Drawing Substitution Forward",
          "Similar Drawing Substitution Backward"
        ]
      if (subName === "Inbetween")
        return ["Linear", "Ease In", "Ease Out", "Ease In/Out"]
      if (subName === "Custom Panels")
        return ["Export", "Reset All Default Rooms"]
      if (subName === "Troubleshoot")
        return ["Open Log Folder", "Reset Preferences"]
      return []
    }

    function executeEntry(menuName, rawLabel, fullPath) {

      // 1. Export formats
      const exportMap = {
        "Export Current Scene": "scene",
        "Export Soundtrack": "soundtrack",
        "Export Exchange Digital Time Sheet (XDTS)": "xdts",
        "Export Open Cel Animation (OCA)": "oca",
        "Export Xsheet to PDF": "pdf",
        "Export Stop Motion Image Sequence": "sequence",
        "Export TVPaint JSON File": "tvpaint",
        "Export Camera Track": "camera"
      }
      if (rawLabel === "Export Animated GIF") {
        const gif = appStudio.exportGif(root.frameHolds)
        root.statusBanner = gif.length ? ("Exported GIF: " + gif.split("/").pop()) : "GIF export failed"
        return
      }
      if (exportMap[rawLabel]) {
        const out = appStudio.exportFormat(exportMap[rawLabel], root.frameHolds)
        root.statusBanner = out.length ? ("Exported: " + out.split("/").pop()) : "Export failed"
        return
      }

      // 2. Recent file path entries
      if (fullPath && fullPath.length > 0) {
        appStudio.loadScene(fullPath)
        root.stripRevision += 1
        root.statusBanner = "Opened: " + rawLabel
        return
      }

      // 3. View checkable overlays (keep View menu open so checkmarks toggle live)
      if (menuName === "view" && root.isViewItemCheckable(rawLabel)) {
        if (rawLabel === "Symmetry Guide")
          appStudio.symmetryEnabled = !appStudio.symmetryEnabled
        else if (rawLabel === "Perspective Grids")
          appStudio.perspectiveGrid = !appStudio.perspectiveGrid
        else if (rawLabel === "Safe Area")
          root.safeAreaVisible = !root.safeAreaVisible
        else if (rawLabel === "Grids and Overlays")
          root.gridVisible = !root.gridVisible
        else if (rawLabel === "Guide")
          root.optSceneOverlay = !root.optSceneOverlay
        else
          root.toggleViewCheck(rawLabel)
        root.statusBanner = rawLabel
        return
      }

      // 4. Direct flat switch covering every menu & submenu button (no silent catch swallowing errors)
      switch (rawLabel) {
      // File
      case "New Scene":
        appStudio.resetNewScene()
        root.levelNameIndex = 0
        root.smLevelName = "A"
        root.frameHolds = [1]
        root.viewerPanX = 0.0
        root.viewerPanY = 0.0
        root.viewerZoom = 1.0
        root.viewerAngle = 0.0
        root.stripRevision += 1
        root.statusBanner = "New scene created (Level A, Frame 1)"
        return
      case "New Project...":
      case "Project Settings...":
        root.startupTab = 1
        root.startupOpen = true
        root.statusBanner = rawLabel
        return
      case "Quit":
        appStudio.saveScene()
        root.startupTab = 0
        root.startupOpen = true
        root.statusBanner = "Saved & returned to Start screen"
        return
      case "Save":
      case "Delete Frames...":
        deleteFramesPopup.open()
        break
      case "Save All":
      case "Save Scene":
      case "Save Default Settings":
      case "Save Level":
      case "Save All Levels":
      case "Save Sub-Scene As...":
        appStudio.saveScene()
        break
      case "Save Scene As...":
      case "Save Level As...":
        root.saveAsModalOpen = true
        break
      case "Save Scene Version...": {
        const v = appStudio.saveSceneVersion()
        root.statusBanner = "Saved: " + v.split("/").pop()
        return
      }
      case "Revert Scene":
      case "Reload":
      case "Revert to Cleaned Up":
        if (appStudio.scenePath && appStudio.scenePath.length > 0)
          appStudio.loadScene(appStudio.scenePath)
        else
          appStudio.resetNewScene()
        root.stripRevision += 1
        root.statusBanner = rawLabel + " complete"
        return
      case "Load Scene...":
      case "Load Color Model...":
      case "Import Toonz Lip Sync File...":
      case "Import Open Cel Animation (OCA)":
      case "Load Level...":
      case "Replace Level...":
      case "Tracking...":
      case "Apply Lip Sync to Column":
        appStudio.pickSystemSceneFile()
        break
      case "Load Folder...":
      case "Load As Sub-Scene...":
      case "Load Project...":
      case "New Folder":
      case "Replace Parent Directory...":
      case "Open Log Folder":
      case "Open Reports Folder...":
        appStudio.pickSystemFolder()
        break
      case "Convert File...":
      case "Print Current Frame":
      case "Export Level":
      case "Render":
      case "Save Previewed Frames":
      case "Fast Render to MP4": {
        const mp4 = appStudio.exportMp4(root.frameHolds)
        root.statusBanner = mp4.length ? ("Exported MP4: " + mp4.split("/").pop()) : "MP4 export failed"
        return
      }
      case "Save and Render": {
        appStudio.saveScene()
        const mp4 = appStudio.exportMp4(root.frameHolds)
        root.statusBanner = mp4.length ? ("Saved & exported: " + mp4.split("/").pop()) : "MP4 export failed"
        return
      }
      case "New Output":
      case "Export":
        appStudio.exportFormat("sequence", root.frameHolds)
        break
      case "Print Xsheet":
        appStudio.exportFormat("pdf", root.frameHolds)
        break
      case "Run Script...":
        root.runScriptModalOpen = true
        break
      case "Preferences...":
        root.preferencesModalOpen = true
        break
      case "Configure Shortcuts...":
        root.shortcutsModalOpen = true
        break
      case "Clear Cache Folder":
        appStudio.clearCacheFolder()
        root.stripRevision += 1
        break
      case "Clear Recent Scene File List":
        appStudio.clearRecentSceneFiles()
        break
      case "Clear Recent Project List":
        appStudio.clearRecentProjects()
        break
      case "Clear Recent Level File List":
        appStudio.clearRecentLevelFiles()
        break

      // Edit
      case "Undo":
        appStudio.undo()
        break
      case "Redo":
        appStudio.redo()
        break
      case "Cut":
        appStudio.cutCurrentFrame()
        break
      case "Copy":
        appStudio.copyCurrentFrame()
        break
      case "Paste Insert":
      case "Paste as a Copy":
        appStudio.pasteFrame(true, false)
        break
      case "Paste Insert Below/Before":
        appStudio.pasteFrame(true, true)
        break
      case "Paste Into":
      case "Merge":
      case "Merge Tlv Levels...":
      case "Merge Levels":
      case "Collapse":
        appStudio.pasteFrame(false, false)
        break
      case "Insert":
      case "Insert Frame":
      case "Create Blank Drawing":
      case "Add Frames...":
        appStudio.insertBlankFrame(false)
        break
      case "Insert Below/Before":
        appStudio.insertBlankFrame(true)
        break
      case "Delete":
      case "Clear Frames":
      case "Delete Match Lines":
        appStudio.clearCurrentFrame()
        break
      case "Remove Cells":
      case "Remove Frame":
      case "Remove Empty Columns":
      case "Remove All Unused Levels":
        appStudio.removeCurrentFrame()
        break
      case "Select All":
      case "Invert Selection":
      case "Group":
      case "Ungroup":
      case "Enter Group":
      case "Exit Group":
      case "Guided Tweening Controls":
      case "Align and Distribute Panel":
        appStudio.activeTool = "selection"
        break
      case "Move to Front":
      case "Move Forward One":
      case "Roll Up":
        appStudio.reorderFrames("Roll Up")
        break
      case "Move Back One":
      case "Move to Back":
      case "Roll Down":
        appStudio.reorderFrames("Roll Down")
        break

      // Scene & Camera & Settings
      case "Camera Settings...":
        root.sceneSettingsOpen = false
        root.cameraSettingsOpen = true
        break
      case "Scene Settings...":
      case "Level Settings...":
      case "Canvas Size...":
      case "Preview Settings...":
      case "Output Settings...":
      case "Cleanup Settings...":
      case "Cleanup Settings":
        root.cameraSettingsOpen = false
        root.sceneSettingsOpen = true
        break
      case "Open Sub-Scene":
      case "Close Sub-Scene":
      case "Explode Sub-Scene":
      case "Toggle Edit In Place":
      case "Schematic":
      case "FX Browser":
      case "FX Editor":
        root.activeRoom = (root.activeRoom === "FX") ? "2D" : "FX"
        break
      case "Resequence":
      case "Autoexpose":
      case "Autorenumber":
      case "Fill In Empty Cells": {
        const synced = []
        for (let i = 0; i < appStudio.frameCount; ++i)
          synced.push(Math.max(1, root.holdFor(i)))
        root.frameHolds = synced
        break
      }
      case "Clone Sub-Scene":
      case "Duplicate Drawing":
      case "Clone Cells":
      case "Repeat...":
        appStudio.copyCurrentFrame()
        appStudio.pasteFrame(true, false)
        break
      case "Insert Multiple Keys":
      case "Set Multiple Stop Frames":
      case "Time Stretch...":
        root.setHoldFor(appStudio.currentFrame, Math.max(2, root.holdFor(appStudio.currentFrame) * 2))
        break
      case "Remove Multiple Keys":
      case "Remove Multiple Stop Frames":
      case "Auto Input Cell Number...":
      case "Reframe on 1's":
      case "Reset Step":
        root.setHoldFor(appStudio.currentFrame, 1)
        break
      case "Convert to use Implicit Holds": {
        const imp = []
        for (let i = 0; i < appStudio.frameCount; ++i)
          imp.push(1)
        root.frameHolds = imp
        break
      }
      case "Convert to use Explicit Holds": {
        const exp = []
        for (let i = 0; i < appStudio.frameCount; ++i)
          exp.push(Math.max(2, root.holdFor(i)))
        root.frameHolds = exp
        break
      }

      // Level & Effects & Cleanup
      case "New Level...":
      case "New Raster Level":
      case "New Smart Raster Level":
      case "New Vector Level":
      case "New Note Level":
        root.nextLevelName()
        appStudio.insertBlankFrame(false)
        break
      case "Renumber...":
        root.levelNameIndex = 0
        root.smLevelName = root.currentLevelName()
        break
      case "Info...":
        root.statusBanner = "Level " + root.currentLevelName() + " | " + appStudio.frameCount + " frames | " + appStudio.fps + " fps"
        return
      case "Brightness and Contrast...":
      case "Adjust Levels...":
      case "Adjust Thickness...":
      case "Antialias...":
      case "Binarize...":
      case "Color Fade...":
      case "Remove Vector Overflow":
      case "Replace Vectors with Simplified Vectors":
      case "Convert to Vectors...":
      case "Vectors to Smart Raster":
      case "Apply Match Lines...":
      case "Cleanup":
        appStudio.applyFrameEffect(rawLabel)
        break

      // Cells timing
      case "Reverse":
      case "Swing":
      case "Random":
        appStudio.reorderFrames(rawLabel)
        break
      case "Reframe on 2's":
      case "Step 2":
      case "Each 2":
        root.setHoldFor(appStudio.currentFrame, 2)
        break
      case "Reframe on 3's":
      case "Step 3":
      case "Each 3":
        root.setHoldFor(appStudio.currentFrame, 3)
        break
      case "Reframe on 4's":
      case "Step 4":
      case "Each 4":
        root.setHoldFor(appStudio.currentFrame, 4)
        break
      case "Reframe with Empty Inbetweens...":
        root.setHoldFor(appStudio.currentFrame, 2)
        appStudio.insertBlankFrame(false)
        break
      case "Increase Step":
        root.setHoldFor(appStudio.currentFrame, root.holdFor(appStudio.currentFrame) + 1)
        break
      case "Decrease Step":
        root.setHoldFor(appStudio.currentFrame, Math.max(1, root.holdFor(appStudio.currentFrame) - 1))
        break
      case "Loop Frames":
        root.loopStart = 0
        root.loopEnd = Math.max(0, appStudio.frameCount - 1)
        root.loopEnabled = true
        break
      case "Remove Frame Loop":
        root.loopEnabled = false
        break
      case "Stop Frame Hold":
        root.setHoldFor(appStudio.currentFrame, Math.max(1, appStudio.fps))
        break
      case "Linear":
      case "Ease In":
      case "Ease Out":
      case "Ease In/Out":
        appStudio.copyCurrentFrame()
        appStudio.pasteFrame(true, false)
        appStudio.applyFrameEffect("Color Fade...")
        break

      // Play & Render & Cleanup preview
      case "Play":
      case "Preview":
      case "Preview Cleanup":
      case "Camera Test":
      case "Inbetween Flip":
        root.holdTick = 0
        root.playDir = 1
        if (!appStudio.playing)
          appStudio.togglePlay()
        break
      case "Pause":
        if (appStudio.playing)
          appStudio.togglePlay()
        break
      case "Loop":
      case "Link Flipbooks":
        root.loopEnabled = !root.loopEnabled
        break
      case "Ping Pong":
        root.pingPong = !root.pingPong
        root.playDir = 1
        break
      case "First Frame":
        appStudio.currentFrame = 0
        break
      case "Last Frame":
        appStudio.currentFrame = Math.max(0, appStudio.frameCount - 1)
        break
      case "Previous Frame":
      case "Previous Step":
      case "Previous Drawing":
      case "Previous Key":
      case "Drawing Substitution Backward":
      case "Similar Drawing Substitution Backward": {
        const n = Math.max(1, appStudio.frameCount)
        appStudio.currentFrame = (appStudio.currentFrame - 1 + n) % n
        break
      }
      case "Next Frame":
      case "Next Step":
      case "Next Drawing":
      case "Next Key":
      case "Drawing Substitution Forward":
      case "Similar Drawing Substitution Forward":
        appStudio.currentFrame = (appStudio.currentFrame + 1) % Math.max(1, appStudio.frameCount)
        break

      // View resets & Panels
      case "Reset Shift":
        root.viewerPanX = 0.0
        root.viewerPanY = 0.0
        root.viewerZoom = 1.0
        root.viewerAngle = 0.0
        break
      case "Toggle Maximize Panel":
      case "Toggle Main Window's Full Screen Mode":
        root.stripOpen = !root.stripOpen
        root.drawerOpen = !root.drawerOpen
        break
      case "Style Editor":
      case "Palette":
      case "Studio Palette":
      case "Color Model":
        root.paletteOpen = !root.paletteOpen
        break
      case "Display in Level Strip":
      case "Level Strip":
      case "Scene Cast":
      case "Expose in Scene":
      case "Command Bar":
      case "Toolbar":
      case "Tool Option Bar":
      case "Preproduction Board":
      case "Batch Servers":
        root.stripOpen = !root.stripOpen
        break
      case "Xsheet":
      case "Timeline":
        root.drawerOpen = !root.drawerOpen
        break
      case "Function Editor":
        root.activeRoom = "Timing"
        break
      case "File Browser":
      case "Locator":
        root.activeRoom = "Browser"
        break
      case "History":
      case "Message Center":
      case "Tasks":
        root.activeRoom = "History"
        break
      case "Record Audio":
        root.statusBanner = appStudio.toggleMicRecording()
        return
      case "Stop Motion Controls":
      case "Motion Paths":
        root.activeRoom = "StopMotion"
        if (rawLabel === "Motion Paths")
          root.stopMotionTab = 5
        break
      case "Startup Popup...":
        root.startupOpen = true
        break
      case "Viewer":
      case "ComboViewer":
      case "Flipbook":
        root.activeRoom = "2D"
        break
      case "Reset All Default Rooms":
        root.activeRoom = "2D"
        root.stripOpen = true
        root.drawerOpen = true
        root.viewerZoom = 1.0
        root.viewerPanX = 0.0
        root.viewerPanY = 0.0
        root.viewerAngle = 0.0
        break
      case "Reset Preferences":
        appStudio.brushSize = 8.27
        appStudio.brushHardness = 100
        appStudio.brushSmooth = 0
        appStudio.brushOpacityMax = 100
        root.viewerZoom = 1.0
        root.viewerPanX = 0.0
        root.viewerPanY = 0.0
        root.viewerAngle = 0.0
        break

      // Help
      case "Online Manual...":
        Qt.openUrlExternally("https://readthedocs.io")
        break
      case "What's New...":
        Qt.openUrlExternally("https://tahoma2d.org")
        break
      case "Community Forum...":
        Qt.openUrlExternally("https://tahoma2d.org")
        break
      case "Report a Bug...":
        Qt.openUrlExternally("https://github.com")
        break
      case "Tips...":
        root.statusBanner = "Tip: 1 finger draws/drags; 2 fingers pinch-zoom"
        return
      case "About Tahoma2D...":
        root.statusBanner = "Tahoma2D Mobile (BSD-3-Clause)"
        return
      default:
        break
      }

      if (rawLabel.indexOf("Open Recent Project:") === 0) {
        root.startupTab = 0
        root.startupOpen = true
      }
      root.statusBanner = rawLabel
      root.stripRevision += 1
    }

    // Backdrop strictly behind primary & secondary columns
    Item {
      anchors.fill: parent
      TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: {
          root.pressedMenuKey = ""
          root.openSubmenu = ""
          root.openMenu = ""
        }
      }
    }

    Item {
      id: unifiedMenuRow
      anchors.fill: parent

      readonly property bool openFromRight: root.openMenuAnchorX > (topMenuOverlay.width * 0.5)
      readonly property real colW: Math.min(218, Math.floor((topMenuOverlay.width - 12) * 0.48))

      Rectangle {
        id: primaryColBox
        y: 0
        width: unifiedMenuRow.colW
        x: unifiedMenuRow.openFromRight
           ? Math.max(4, Math.min(topMenuOverlay.width - width - 4, root.openMenuAnchorRight - width))
           : Math.max(4, Math.min(topMenuOverlay.width - width - 4, root.openMenuAnchorX))
        height: Math.min(topMenuOverlay.height - 40, primaryList.contentHeight + 8)
        color: "#2F2F2F"
        border.color: "#5A5A5A"
        border.width: 1
        clip: true

        ListView {
          id: primaryList
          anchors.fill: parent
          anchors.margins: 4
          spacing: 1
          boundsBehavior: Flickable.StopAtBounds
          model: topMenuOverlay.menuCatalog[root.openMenu] || []
          delegate: Rectangle {
            width: primaryList.width
            height: 32
            color: (rowTap.pressed || root.flashMenuRow === (root.openMenu + ":" + modelData.label) ||
                    (modelData.sub && root.openSubmenu === modelData.label))
                   ? "#B85BA4" : "transparent"

            Rectangle {
              id: viewChk
              readonly property bool showBox: root.openMenu === "view" && root.isViewItemCheckable(modelData.label)
              readonly property bool checked: showBox && root.isViewItemChecked(modelData.label)
              visible: showBox
              x: 6
              width: 14
              height: 14
              radius: 2
              anchors.verticalCenter: parent.verticalCenter
              color: checked ? "#B85BA4" : "#222222"
              border.color: checked ? "#E0A4D3" : "#666666"
              border.width: 1
              Text {
                anchors.centerIn: parent
                visible: viewChk.checked
                text: "✓"
                color: "#FFFFFF"
                font.pixelSize: 10
                font.bold: true
              }
            }

            Text {
              x: viewChk.showBox ? 25 : 8
              width: parent.width - (modelData.sub ? 28 : 14) - (viewChk.showBox ? 18 : 0)
              elide: Text.ElideRight
              anchors.verticalCenter: parent.verticalCenter
              text: modelData.label
              color: "#E8E8E8"
              font.pixelSize: 11
            }

            Text {
              visible: !!modelData.sub
              anchors.right: parent.right
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              text: unifiedMenuRow.openFromRight ? "<" : ">"
              color: "#CFCFCF"
              font.pixelSize: 11
            }

            MouseArea {
              id: rowTap
              anchors.fill: parent
              preventStealing: true
              acceptedButtons: Qt.AllButtons
              onPressed: {
                root.flashMenuRow = root.openMenu + ":" + modelData.label
              }
              onClicked: {
                const isSub = !!modelData.sub
                const menuName = root.openMenu
                const label = modelData.label
                overlayFlashTimer.restart()
                if (isSub) {
                  root.openSubmenu = (root.openSubmenu === label) ? "" : label
                  return
                }
                const keepView = (menuName === "view" && root.isViewItemCheckable(label))
                const overlayRef = topMenuOverlay
                overlayRef.executeEntry(menuName, label, "")
                if (!keepView) {
                  root.openSubmenu = ""
                  root.openMenu = ""
                }
              }
            }
          }
        }
      }

      Rectangle {
        id: secondaryColBox
        visible: root.openSubmenu !== ""
        y: 0
        width: unifiedMenuRow.colW
        readonly property bool fitsRight: (primaryColBox.x + primaryColBox.width + 2 + width) <= (topMenuOverlay.width - 4)
        readonly property bool expandLeft: unifiedMenuRow.openFromRight ? (primaryColBox.x - 2 - width >= 4) : !fitsRight
        x: expandLeft
           ? Math.max(4, primaryColBox.x - width - 2)
           : Math.min(topMenuOverlay.width - width - 4, primaryColBox.x + primaryColBox.width + 2)
        height: Math.min(topMenuOverlay.height - 40, secondaryList.contentHeight + 8)
        color: "#2F2F2F"
        border.color: "#5A5A5A"
        border.width: 1
        clip: true

        ListView {
          id: secondaryList
          anchors.fill: parent
          anchors.margins: 4
          spacing: 1
          boundsBehavior: Flickable.StopAtBounds
          model: topMenuOverlay.subItemsFor(root.openSubmenu)
          delegate: Rectangle {
            readonly property var parts: String(modelData).split("|")
            readonly property string displayLabel: parts[0]
            readonly property string fullPath: parts.length > 1 ? parts[1] : ""
            width: secondaryList.width
            height: 32
            color: (subTap.pressed || root.flashMenuRow === ("sub:" + parent.displayLabel)) ? "#B85BA4" : "transparent"

            Text {
              x: 8
              width: parent.width - 16
              elide: Text.ElideMiddle
              anchors.verticalCenter: parent.verticalCenter
              text: parent.displayLabel
              color: "#E8E8E8"
              font.pixelSize: 11
            }

            MouseArea {
              id: subTap
              anchors.fill: parent
              preventStealing: true
              acceptedButtons: Qt.AllButtons
              onPressed: {
                root.flashMenuRow = "sub:" + parent.displayLabel
              }
              onClicked: {
                const menuName = root.openMenu
                const label = parent.displayLabel
                const path = parent.fullPath
                const overlayRef = topMenuOverlay
                overlayFlashTimer.restart()
                overlayRef.executeEntry(menuName, label, path)
                root.openSubmenu = ""
                root.openMenu = ""
              }
            }
          }
        }
      }
    }
  }



  Rectangle {
    id: studioGraphModal
    visible: root.studioGraphModalOpen === true
    width: Math.min(460, parent.width - 14)
    height: Math.min(390, parent.height - 18)
    radius: 4
    color: "#363636"
    border.color: "#1B1B1B"
    border.width: 1
    anchors.centerIn: parent
    z: 212
    clip: true

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent

      Rectangle {
        width: parent.width
        height: 28
        color: "#2C2C2C"
        Text {
          anchors.centerIn: parent
          text: "Columns, FX Graph, Live Rig, Audio & Batch"
          color: "#FFFFFF"
          font.pixelSize: 12
          font.bold: true
        }
        StudioBtn {
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          width: 24
          height: 20
          text: "X"
          onClicked: root.studioGraphModalOpen = false
        }
      }

      Flickable {
        width: parent.width
        height: parent.height - 28
        contentHeight: graphBodyCol.implicitHeight + 16
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
          id: graphBodyCol
          x: 10
          y: 8
          width: parent.width - 20
          spacing: 7

          Row {
            spacing: 6
            StudioBtn {
              height: 24
              text: "+ Column"
              onClicked: {
                appStudio.addColumnLayer("")
                root.statusBanner = "Columns: " + appStudio.columnNames.join(", ")
              }
            }
            StudioBtn {
              height: 24
              text: "FX: " + root.selectedFxEffect.replace("...", "")
              onClicked: {
                const fxList = [
                  "Brightness and Contrast...",
                  "Adjust Levels...",
                  "Adjust Thickness...",
                  "Antialias...",
                  "Binarize...",
                  "Color Fade..."
                ]
                const nextIdx = (fxList.indexOf(root.selectedFxEffect) + 1) % fxList.length
                root.selectedFxEffect = fxList[nextIdx]
              }
            }
            StudioBtn {
              height: 24
              active: true
              text: "Wire -> Output"
              onClicked: {
                appStudio.connectFxNode("Col1", "Output", root.selectedFxEffect)
                root.stripRevision += 1
                root.statusBanner = "Wired FX: " + root.selectedFxEffect
              }
            }
          }

          Repeater {
            model: appStudio.columnNames
            delegate: Row {
              readonly property int colIdx: index
              readonly property bool colVis: index < appStudio.columnVisibleList.length ? appStudio.columnVisibleList[index] : true
              readonly property real colAlpha: index < appStudio.columnOpacityList.length ? appStudio.columnOpacityList[index] : 1.0
              spacing: 6
              StudioBtn {
                width: 68
                height: 22
                active: parent.colVis
                text: (parent.colVis ? "Eye: " : "Off: ") + modelData
                onClicked: {
                  appStudio.setColumnVisible(parent.colIdx, !parent.colVis)
                  root.stripRevision += 1
                }
              }
              Slider {
                width: 140
                height: 22
                from: 0.0
                to: 1.0
                value: parent.colAlpha
                onMoved: {
                  appStudio.setColumnOpacity(parent.colIdx, value)
                  root.stripRevision += 1
                }
              }
              Text {
                anchors.verticalCenter: parent.verticalCenter
                color: "#DCDCDC"
                font.pixelSize: 10
                text: Math.round(parent.colAlpha * 100) + "%"
              }
              StudioBtn {
                height: 22
                text: parent.colIdx < appStudio.columnBlendModeList.length ? appStudio.columnBlendModeList[parent.colIdx] : "Normal"
                onClicked: {
                  const modes = ["Normal", "Multiply", "Screen", "Add"]
                  const cur = parent.colIdx < appStudio.columnBlendModeList.length ? appStudio.columnBlendModeList[parent.colIdx] : "Normal"
                  appStudio.setColumnBlendMode(parent.colIdx, modes[(modes.indexOf(cur) + 1) % modes.length])
                  root.stripRevision += 1
                }
              }
              StudioBtn {
                width: 24
                height: 22
                text: "↑"
                onClicked: {
                  if (parent.colIdx > 0)
                    appStudio.moveColumnOrder(parent.colIdx, parent.colIdx - 1)
                }
              }
              StudioBtn {
                width: 24
                height: 22
                text: "↓"
                onClicked: {
                  if (parent.colIdx + 1 < appStudio.columnNames.length)
                    appStudio.moveColumnOrder(parent.colIdx, parent.colIdx + 1)
                }
              }
            }
          }

          Row {
            spacing: 6
            StudioBtn {
              height: 24
              active: root.activeRigMode === "bezier"
              text: "On-Sheet Bézier"
              onClicked: {
                root.activeRigMode = (root.activeRigMode === "bezier") ? "" : "bezier"
                root.studioGraphModalOpen = false
                root.statusBanner = "Drag purple handle on canvas to edit Bézier curve"
              }
            }
            StudioBtn {
              height: 24
              active: root.activeRigMode === "bone"
              text: "On-Sheet Bone"
              onClicked: {
                root.activeRigMode = (root.activeRigMode === "bone") ? "" : "bone"
                root.studioGraphModalOpen = false
                root.statusBanner = "Drag purple handle on canvas to rotate bone"
              }
            }
            StudioBtn {
              height: 24
              active: root.activeRigMode === "plastic"
              text: "On-Sheet Plastic"
              onClicked: {
                root.activeRigMode = (root.activeRigMode === "plastic") ? "" : "plastic"
                root.studioGraphModalOpen = false
                root.statusBanner = "Drag purple handle on canvas to warp Plastic mesh"
              }
            }
          }

          Row {
            spacing: 5
            Text { anchors.verticalCenter: parent.verticalCenter; color: "#DCDCDC"; font.pixelSize: 10; text: "Trim s:" }
            TextField {
              id: trimStartField
              width: 44; height: 22; color: "#FFFFFF"; font.pixelSize: 10
              text: "0.0"
              background: Rectangle { radius: 2; color: "#222222"; border.color: "#555555"; border.width: 1 }
            }
            TextField {
              id: trimEndField
              width: 44; height: 22; color: "#FFFFFF"; font.pixelSize: 10
              text: "5.0"
              background: Rectangle { radius: 2; color: "#222222"; border.color: "#555555"; border.width: 1 }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; color: "#DCDCDC"; font.pixelSize: 10; text: "Gain:" }
            TextField {
              id: gainField
              width: 40; height: 22; color: "#FFFFFF"; font.pixelSize: 10
              text: "1.0"
              background: Rectangle { radius: 2; color: "#222222"; border.color: "#555555"; border.width: 1 }
            }
            StudioBtn {
              height: 22
              text: "PCM Lip-Sync"
              onClicked: {
                appStudio.setAudioEdit(parseFloat(trimStartField.text) || 0.0,
                                       parseFloat(trimEndField.text) || 0.0,
                                       parseFloat(gainField.text) || 1.0)
                const cues = appStudio.analyzeAudioLipSync()
                root.waveformBars = appStudio.audioWaveformPeaks(32)
                root.statusBanner = "PCM Lip-Sync: " + cues.slice(0, 8).join(" ")
              }
            }
          }

          Row {
            spacing: 6
            StudioBtn {
              height: 24
              text: "Batch MP4 (All)"
              onClicked: {
                const out = appStudio.renderBatchRange(0, Math.max(0, appStudio.frameCount - 1), "mp4")
                root.statusBanner = out.length ? ("Batch MP4: " + out.split("/").pop()) : "Batch MP4 failed"
              }
            }
            StudioBtn {
              height: 24
              text: "Batch GIF (All)"
              onClicked: {
                const out = appStudio.renderBatchRange(0, Math.max(0, appStudio.frameCount - 1), "gif")
                root.statusBanner = out.length ? ("Batch GIF: " + out.split("/").pop()) : "Batch GIF failed"
              }
            }
          }

          Row {
            spacing: 5
            StudioBtn {
              height: 22
              text: "Interpolate Rig"
              onClicked: {
                appStudio.applyRigTimelineInterpolation()
                root.stripRevision += 1
                root.statusBanner = "Interpolated rig keyframes across frames"
              }
            }
            StudioBtn {
              height: 22
              text: "2-Bone IK"
              onClicked: {
                appStudio.solveTwoBoneIk(root.rigPtX, root.rigPtY, 0.25, 0.25)
                root.stripRevision += 1
                root.statusBanner = "Solved 2-bone IK chain"
              }
            }
            StudioBtn {
              height: 22
              text: "Load .pli"
              onClicked: {
                const ok = appStudio.loadVectorSidecar()
                root.stripRevision += 1
                root.statusBanner = ok ? "Loaded vectors.pli.json" : "No saved vectors.pli.json"
              }
            }
            StudioBtn {
              height: 22
              text: "Mix Audio"
              onClicked: {
                const mixed = appStudio.mixProjectAudioClips()
                root.statusBanner = mixed.length ? ("Mixed: " + mixed.split("/").pop()) : "No audio clips found"
              }
            }
            StudioBtn {
              height: 22
              text: "Bone Chain"
              onClicked: {
                appStudio.applyBoneChain([8, -12, 6])
                root.stripRevision += 1
                root.statusBanner = "Applied 3-bone chain"
              }
            }
            StudioBtn {
              height: 22
              text: "Mesh Warp"
              onClicked: {
                appStudio.applyTriangulatedMeshWarp(6, 6, 0.35, -0.2)
                root.stripRevision += 1
                root.statusBanner = "Applied 6x6 triangulated mesh warp"
              }
            }
            StudioBtn {
              height: 22
              text: "Camera"
              onClicked: appStudio.captureCameraFrame()
            }
          }

          Row {
            width: parent.width
            spacing: 5
            TextField {
              id: shaderKernelInput
              width: Math.max(120, parent.width - 96)
              height: 22
              color: "#FFFFFF"
              font.pixelSize: 10
              text: "return [255-r, 255-g, 255-b, a];"
              background: Rectangle { radius: 2; color: "#222222"; border.color: "#555555"; border.width: 1 }
            }
            StudioBtn {
              width: 88
              height: 22
              text: "Run Shader"
              onClicked: {
                appStudio.applyCustomShaderKernel(shaderKernelInput.text)
                root.stripRevision += 1
                root.statusBanner = "Applied pixel shader kernel"
              }
            }
          }

          Row {
            height: 22
            spacing: 2
            Repeater {
              model: root.waveformBars
              delegate: Rectangle {
                width: 6
                height: Math.max(2, Math.round(modelData * 20))
                anchors.bottom: parent.bottom
                color: "#B85BA4"
              }
            }
          }
          StudioBtn {
            height: 22
            active: root.experimentalLabsEnabled
            text: root.experimentalLabsEnabled ? "Experimental Labs: ON" : "Experimental Labs: OFF"
            onClicked: root.experimentalLabsEnabled = !root.experimentalLabsEnabled
          }

          Row {
            visible: root.experimentalLabsEnabled
            spacing: 5
            StudioBtn {
              height: 22
              text: "Save .tlv"
              onClicked: {
                const out = appStudio.saveColormapTlv()
                root.statusBanner = out.length ? ("Exp TLV: " + out.split("/").pop()) : "TLV failed"
              }
            }
            StudioBtn {
              height: 22
              text: "Run Plugin"
              onClicked: {
                root.statusBanner = appStudio.loadExperimentalPluginManifest()
                root.stripRevision += 1
              }
            }
            StudioBtn {
              height: 22
              text: "FABRIK 4-IK"
              onClicked: {
                appStudio.solveFabrikChain(root.rigPtX, root.rigPtY, 4)
                root.stripRevision += 1
                root.statusBanner = "Solved 4-joint FABRIK chain"
              }
            }
            StudioBtn {
              height: 22
              text: "Pin 8x8 Mesh"
              onClicked: {
                appStudio.applyExperimentalMeshPin(root.rigPtX, root.rigPtY, 0.25, -0.2)
                root.stripRevision += 1
                root.statusBanner = "Applied experimental 8x8 pin warp"
              }
            }
          }
          Text {
            width: parent.width
            wrapMode: Text.Wrap
            color: "#DCDCDC"
            font.pixelSize: 10
            text: appStudio.lipSyncCues.length ? ("Cues: " + appStudio.lipSyncCues.slice(0, 14).join(" ")) : ""
          }
        }
      }
    }
  }

  Item {
    id: liveCanvasRigOverlay
    visible: root.activeRigMode !== ""
    anchors.fill: parent
    anchors.topMargin: 28
    z: 9500
    Row {
      visible: root.activeRigMode === "bezier"
      anchors.left: parent.left
      anchors.leftMargin: 10
      anchors.top: parent.top
      anchors.topMargin: 10
      spacing: 4
      Repeater {
        model: ["P0", "C1", "C2", "P1"]
        delegate: StudioBtn {
          height: 24
          active: root.rigBezierHandle === index
          text: modelData
          onClicked: root.rigBezierHandle = index
        }
      }
      StudioBtn {
        height: 24
        text: "Save .pli"
        onClicked: {
          const p = appStudio.saveVectorBinaryPli()
          root.statusBanner = "Saved: " + p.split("/").pop()
        }
      }
    }

    Rectangle {
      id: rigHandleKnob
      x: root.rigPtX * liveCanvasRigOverlay.width - width * 0.5
      y: root.rigPtY * liveCanvasRigOverlay.height - height * 0.5
      width: 30
      height: 30
      radius: 15
      color: "#B85BA4"
      border.color: "#FFFFFF"
      border.width: 2

      MouseArea {
        anchors.fill: parent
        preventStealing: true
        onPositionChanged: (mouse) => {
          const gp = mapToItem(liveCanvasRigOverlay, mouse.x, mouse.y)
          const nx = Math.max(0.0, Math.min(1.0, gp.x / Math.max(1.0, liveCanvasRigOverlay.width)))
          const ny = Math.max(0.0, Math.min(1.0, gp.y / Math.max(1.0, liveCanvasRigOverlay.height)))
          const dx = nx - root.rigPtX
          const dy = ny - root.rigPtY
          root.rigPtX = nx
          root.rigPtY = ny
          if (root.activeRigMode === "bezier") {
            appStudio.moveBezierHandle(0, root.rigBezierHandle, nx, ny)
          } else if (root.activeRigMode === "bone") {
            appStudio.applyBoneRotate(0.5, 0.5, (nx - 0.5) * 90.0)
          } else if (root.activeRigMode === "plastic") {
            appStudio.applyPlasticWarp(dx * 6.0, dy * 6.0, 0.35)
          }
          root.stripRevision += 1
        }
      }
    }

    StudioBtn {
      anchors.right: parent.right
      anchors.rightMargin: 10
      anchors.top: parent.top
      anchors.topMargin: 10
      height: 26
      active: true
      text: "Done Rig (" + root.activeRigMode + ")"
      onClicked: {
        appStudio.setRigKeyframe(appStudio.currentFrame, (root.rigPtX - 0.5) * 90.0, 0.0, 0.0)
        appStudio.resetRigSource()
        root.activeRigMode = ""
      }
    }
  }



  Rectangle {
    id: tahomaHexColorPanel
    visible: root.paletteOpen === true || root.hexWheelOpen === true
    width: 256
    height: 332
    radius: 3
    color: "#383838"
    border.color: "#1B1B1B"
    border.width: 1
    x: 8
    y: 62
    z: 220

    function syncBrushColor() {
      appStudio.brushColor = Qt.hsva(
        Math.max(0.0, Math.min(0.9999, root.hexHue)),
        Math.max(0.0, Math.min(1.0, root.hexSat)),
        Math.max(0.0, Math.min(1.0, root.hexVal)),
        Math.max(0.0, Math.min(1.0, root.styleAlpha / 255.0))
      )
      appStudio.brushOpacityMax = Math.round((root.styleAlpha / 255.0) * 100)
      hexRingCanvas.requestPaint()
      svTriCanvas.requestPaint()
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: (mouse) => mouse.accepted = true
    }

    Column {
      anchors.fill: parent
      anchors.margins: 6
      spacing: 6

      // Tab bar: Color | Raster | Texture | Vector | Settings (matches desktop screenshot)
      Row {
        width: parent.width
        spacing: 2
        Repeater {
          model: ["Color", "Raster", "Texture", "Vector", "Settings"]
          delegate: StudioBtn {
            height: 22
            leftPadding: 5
            rightPadding: 5
            active: root.styleEditorTab === modelData
            text: modelData
            onClicked: root.styleEditorTab = modelData
          }
        }
        Item { width: 4; height: 1 }
        StudioBtn {
          width: 20
          height: 22
          leftPadding: 0
          rightPadding: 0
          text: "X"
          onClicked: {
            root.paletteOpen = false
            root.hexWheelOpen = false
          }
        }
      }

      // COLOR TAB: Hexagon hue selector + SV triangle + Alpha bar + live color box
      Column {
        visible: root.styleEditorTab === "Color"
        width: parent.width
        spacing: 6

        Row {
          width: parent.width
          spacing: 6

          // Pointy-top Hexagon Hue Wheel (matches desktop screenshot #1)
          Item {
            width: 118
            height: 116
            Canvas {
              id: hexRingCanvas
              anchors.fill: parent
              onPaint: {
                const ctx = getContext("2d")
                const cx = width * 0.5
                const cy = height * 0.5
                const R = Math.min(width, height) * 0.47
                ctx.clearRect(0, 0, width, height)

                ctx.save()
                ctx.beginPath()
                for (let k = 0; k < 6; ++k) {
                  const a = (Math.PI / 3.0) * k - Math.PI / 2.0
                  const vx = cx + R * Math.cos(a)
                  const vy = cy + R * Math.sin(a)
                  if (k === 0) ctx.moveTo(vx, vy)
                  else ctx.lineTo(vx, vy)
                }
                ctx.closePath()
                ctx.clip()

                const steps = 120
                for (let i = 0; i < steps; ++i) {
                  const a0 = (i / steps) * Math.PI * 2.0
                  const a1 = ((i + 1.5) / steps) * Math.PI * 2.0
                  ctx.beginPath()
                  ctx.moveTo(cx, cy)
                  ctx.arc(cx, cy, R * 1.08, a0, a1)
                  ctx.closePath()
                  ctx.fillStyle = "hsl(" + ((i / steps) * 360.0) + ", 100%, 50%)"
                  ctx.fill()
                }
                const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, R)
                g.addColorStop(0.0, "rgba(0,0,0,1.0)")
                g.addColorStop(0.75, "rgba(0,0,0,0.0)")
                ctx.fillStyle = g
                ctx.fillRect(0, 0, width, height)
                ctx.restore()

                const th = root.hexHue * Math.PI * 2.0
                const rx = cx + Math.cos(th) * (R * 0.72)
                const ry = cy + Math.sin(th) * (R * 0.72)
                ctx.strokeStyle = "#FFFFFF"
                ctx.lineWidth = 1.5
                ctx.strokeRect(rx - 3, ry - 3, 6, 6)
              }
            }
            MouseArea {
              anchors.fill: parent
              preventStealing: true
              function pickHue(mx, my) {
                let a = Math.atan2(my - height * 0.5, mx - width * 0.5) / (Math.PI * 2.0)
                if (a < 0.0) a += 1.0
                root.hexHue = a
                tahomaHexColorPanel.syncBrushColor()
              }
              onPressed: (mouse) => pickHue(mouse.x, mouse.y)
              onPositionChanged: (mouse) => pickHue(mouse.x, mouse.y)
            }
          }

          // Right-hand Saturation / Value triangle (matches desktop screenshot #1)
          Item {
            width: 114
            height: 116
            Canvas {
              id: svTriCanvas
              anchors.fill: parent
              onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.save()
                ctx.beginPath()
                ctx.moveTo(0, 0)
                ctx.lineTo(width, 0)
                ctx.lineTo(width, height)
                ctx.closePath()
                ctx.clip()

                const hueCol = Qt.hsva(root.hexHue, 1.0, 1.0, 1.0).toString()
                const hGrad = ctx.createLinearGradient(0, 0, width, 0)
                hGrad.addColorStop(0.0, "#FFFFFF")
                hGrad.addColorStop(1.0, hueCol)
                ctx.fillStyle = hGrad
                ctx.fillRect(0, 0, width, height)

                const vGrad = ctx.createLinearGradient(0, 0, 0, height)
                vGrad.addColorStop(0.0, "rgba(0,0,0,0)")
                vGrad.addColorStop(1.0, "rgba(0,0,0,1)")
                ctx.fillStyle = vGrad
                ctx.fillRect(0, 0, width, height)
                ctx.restore()

                const px = root.hexSat * width
                const py = (1.0 - root.hexVal) * height
                ctx.strokeStyle = "#FFFFFF"
                ctx.lineWidth = 1.5
                ctx.strokeRect(px - 3, py - 3, 6, 6)
              }
            }
            MouseArea {
              anchors.fill: parent
              preventStealing: true
              function pickSv(mx, my) {
                root.hexSat = Math.max(0.0, Math.min(1.0, mx / Math.max(1.0, width)))
                root.hexVal = Math.max(0.0, Math.min(1.0, 1.0 - (my / Math.max(1.0, height))))
                tahomaHexColorPanel.syncBrushColor()
              }
              onPressed: (mouse) => pickSv(mouse.x, mouse.y)
              onPositionChanged: (mouse) => pickSv(mouse.x, mouse.y)
            }
          }
        }

        // Single A (0..255) alpha bar matching desktop screenshot #1
        Row {
          width: parent.width
          spacing: 6
          Text {
            anchors.verticalCenter: parent.verticalCenter
            color: "#DCDCDC"
            font.pixelSize: 10
            text: "A  " + root.styleAlpha
          }
          Slider {
            width: parent.width - 46
            height: 20
            from: 0
            to: 255
            stepSize: 1
            value: root.styleAlpha
            onMoved: {
              root.styleAlpha = Math.round(value)
              tahomaHexColorPanel.syncBrushColor()
            }
          }
        }

        Rectangle {
          width: parent.width
          height: 44
          color: appStudio.brushColor
          border.color: "#151515"
          border.width: 1
        }
      }

      // RASTER TAB: "- Classic" header + white preview cards matching desktop screenshot
      Column {
        visible: root.styleEditorTab === "Raster"
        width: parent.width
        spacing: 4

        Text {
          color: "#E0E0E0"
          font.pixelSize: 10
          text: "- Classic"
        }

        Grid {
          width: parent.width
          columns: 3
          spacing: 3
          Repeater {
            model: [
              { name: "nobrush", sz: 4.0, hard: 100, smooth: 0, kind: "none" },
              { name: "blend+paint", sz: 12.0, hard: 55, smooth: 25, kind: "blend" },
              { name: "blending-knife", sz: 16.0, hard: 35, smooth: 30, kind: "knife" },
              { name: "blur", sz: 14.0, hard: 20, smooth: 50, kind: "blur" },
              { name: "brush", sz: 8.27, hard: 100, smooth: 0, kind: "brush" },
              { name: "bulk", sz: 24.0, hard: 95, smooth: 10, kind: "bulk" }
            ]
            delegate: Rectangle {
              width: Math.floor((parent.width - 6) / 3)
              height: 66
              color: modelData.kind === "blend" || modelData.kind === "knife" ? "#7C97AB" : "#F5F5F5"
              border.color: root.activeRasterPreset === modelData.name ? "#B85BA4" : "#222222"
              border.width: root.activeRasterPreset === modelData.name ? 2 : 1
              clip: true

              Canvas {
                anchors.fill: parent
                anchors.bottomMargin: 13
                onPaint: {
                  const ctx = getContext("2d")
                  ctx.clearRect(0, 0, width, height)
                  if (modelData.kind === "none") {
                    ctx.strokeStyle = "#CC2211"
                    ctx.lineWidth = 2.5
                    ctx.beginPath()
                    ctx.moveTo(6, 6); ctx.lineTo(width - 6, height - 4)
                    ctx.moveTo(width - 6, 6); ctx.lineTo(6, height - 4)
                    ctx.stroke()
                  } else if (modelData.kind === "brush") {
                    ctx.strokeStyle = "#111111"
                    ctx.lineWidth = 4.5
                    ctx.lineCap = "round"
                    ctx.beginPath()
                    ctx.moveTo(10, height * 0.35)
                    ctx.bezierCurveTo(width * 0.25, height * 0.9, width * 0.5, 4, width * 0.85, height * 0.65)
                    ctx.stroke()
                  } else if (modelData.kind === "bulk") {
                    ctx.strokeStyle = "#111111"
                    ctx.lineWidth = 10
                    ctx.lineCap = "round"
                    ctx.beginPath()
                    ctx.moveTo(12, height * 0.3)
                    ctx.bezierCurveTo(width * 0.4, 2, width * 0.55, height * 0.95, width * 0.88, height * 0.6)
                    ctx.stroke()
                  } else if (modelData.kind === "blur") {
                    const g = ctx.createRadialGradient(width * 0.5, height * 0.5, 2, width * 0.5, height * 0.5, width * 0.45)
                    g.addColorStop(0.0, "rgba(0,0,0,0.85)")
                    g.addColorStop(1.0, "rgba(0,0,0,0.0)")
                    ctx.fillStyle = g
                    ctx.fillRect(0, 0, width, height)
                  } else {
                    ctx.strokeStyle = modelData.kind === "knife" ? "rgba(255,255,255,0.75)" : "rgba(35,55,75,0.7)"
                    ctx.lineWidth = 7
                    ctx.lineCap = "round"
                    ctx.beginPath()
                    ctx.moveTo(8, height * 0.7)
                    ctx.quadraticCurveTo(width * 0.5, height * 0.15, width - 8, height * 0.65)
                    ctx.stroke()
                  }
                }
              }

              Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 13
                color: root.activeRasterPreset === modelData.name ? "#B85BA4" : "#E8E8E8"
                Text {
                  anchors.centerIn: parent
                  width: parent.width - 2
                  elide: Text.ElideRight
                  horizontalAlignment: Text.AlignHCenter
                  text: modelData.name
                  color: root.activeRasterPreset === modelData.name ? "#FFFFFF" : "#151515"
                  font.pixelSize: 8
                }
              }

              MouseArea {
                anchors.fill: parent
                onClicked: {
                  root.activeRasterPreset = modelData.name
                  appStudio.brushSize = modelData.sz
                  appStudio.brushHardness = modelData.hard
                  appStudio.brushSmooth = modelData.smooth
                  root.statusBanner = "Raster: " + modelData.name
                }
              }
            }
          }
        }
      }

      // TEXTURE TAB: "- Textures" header + 6-column swatch grid + "..." custom picker tile
      Column {
        visible: root.styleEditorTab === "Texture"
        width: parent.width
        spacing: 4

        Text {
          color: "#E0E0E0"
          font.pixelSize: 10
          text: "- Textures"
        }

        Grid {
          width: parent.width
          columns: 6
          spacing: 2
          Repeater {
            model: [
              { id: "none", c1: "#2A2A2A", c2: "#CC2211" },
              { id: "slate", c1: "#2C353D", c2: "#506170" },
              { id: "brick", c1: "#6B4E3D", c2: "#9A745D" },
              { id: "checker", c1: "#EFEFEF", c2: "#222222" },
              { id: "dots", c1: "#D9D9D9", c2: "#5C5C5C" },
              { id: "flame", c1: "#C44D1B", c2: "#F2B63D" },
              { id: "leaf", c1: "#3E6B2C", c2: "#7CB342" },
              { id: "bark", c1: "#4E3629", c2: "#85604A" },
              { id: "sky", c1: "#3B6EA5", c2: "#9CC5F0" },
              { id: "stone", c1: "#6E6A63", c2: "#A9A297" },
              { id: "weave", c1: "#B89B72", c2: "#6F5838" },
              { id: "paper", c1: "#E5DFD3", c2: "#B8AF9E" },
              { id: "custom", c1: "#F2F2F2", c2: "#CC2211" }
            ]
            delegate: Rectangle {
              width: Math.floor((parent.width - 10) / 6)
              height: width
              color: modelData.c1
              border.color: root.activeTexturePreset === modelData.id ? "#B85BA4" : "#181818"
              border.width: root.activeTexturePreset === modelData.id ? 2 : 1

              Canvas {
                visible: modelData.id !== "custom"
                anchors.fill: parent
                onPaint: {
                  const ctx = getContext("2d")
                  ctx.fillStyle = modelData.c1
                  ctx.fillRect(0, 0, width, height)
                  ctx.fillStyle = modelData.c2
                  if (modelData.id === "none") {
                    ctx.strokeStyle = "#CC2211"
                    ctx.lineWidth = 2
                    ctx.beginPath()
                    ctx.moveTo(2, 2); ctx.lineTo(width - 2, height - 2)
                    ctx.moveTo(width - 2, 2); ctx.lineTo(2, height - 2)
                    ctx.stroke()
                  } else if (modelData.id === "checker") {
                    const s = Math.max(4, Math.floor(width / 4))
                    for (let y = 0; y < height; y += s)
                      for (let x = 0; x < width; x += s)
                        if (((x / s) + (y / s)) % 2 === 0)
                          ctx.fillRect(x, y, s, s)
                  } else {
                    for (let y = 2; y < height; y += 6)
                      for (let x = (y % 12 === 2 ? 2 : 5); x < width; x += 6)
                        ctx.fillRect(x, y, 3, 3)
                  }
                }
              }

              Text {
                visible: modelData.id === "custom"
                anchors.centerIn: parent
                text: "..."
                color: "#CC2211"
                font.pixelSize: 12
                font.bold: true
              }

              MouseArea {
                anchors.fill: parent
                onClicked: {
                  if (modelData.id === "custom") {
                    appStudio.pickSystemSceneFile()
                  } else {
                    root.activeTexturePreset = modelData.id
                    root.statusBanner = "Texture: " + modelData.id
                  }
                }
              }
            }
          }
        }
      }

      // VECTOR TAB: Tahoma2D vector stroke styles (separate from Settings)
      Column {
        visible: root.styleEditorTab === "Vector"
        width: parent.width
        spacing: 4

        Text {
          color: "#E0E0E0"
          font.pixelSize: 10
          text: "- Vector Styles"
        }

        Grid {
          width: parent.width
          columns: 3
          spacing: 3
          Repeater {
            model: ["Plain", "Airbrush", "Blot", "Calligraphic", "Chalk", "Stipple"]
            delegate: Rectangle {
              width: Math.floor((parent.width - 6) / 3)
              height: 62
              color: "#F5F5F5"
              border.color: root.activeVectorPreset === modelData ? "#B85BA4" : "#222222"
              border.width: root.activeVectorPreset === modelData ? 2 : 1
              Canvas {
                anchors.fill: parent
                anchors.bottomMargin: 13
                onPaint: {
                  const ctx = getContext("2d")
                  ctx.clearRect(0, 0, width, height)
                  ctx.strokeStyle = "#111111"
                  ctx.lineCap = "round"
                  ctx.lineWidth = modelData === "Calligraphic" ? 6 : (modelData === "Airbrush" ? 8 : 3)
                  ctx.beginPath()
                  ctx.moveTo(8, height * 0.65)
                  ctx.quadraticCurveTo(width * 0.5, height * 0.15, width - 8, height * 0.5)
                  ctx.stroke()
                }
              }
              Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 13
                color: root.activeVectorPreset === modelData ? "#B85BA4" : "#E8E8E8"
                Text {
                  anchors.centerIn: parent
                  text: modelData
                  color: root.activeVectorPreset === modelData ? "#FFFFFF" : "#151515"
                  font.pixelSize: 8
                }
              }
              MouseArea {
                anchors.fill: parent
                onClicked: {
                  root.activeVectorPreset = modelData
                  appStudio.processVectorLevel("Convert to Vectors...")
                  root.statusBanner = "Vector style: " + modelData
                }
              }
            }
          }
        }
      }

      // SETTINGS TAB: Autopaint for Lines checkbox matching desktop screenshot
      Column {
        visible: root.styleEditorTab === "Settings"
        width: parent.width
        spacing: 8
        topPadding: 8
        CheckBox {
          checked: root.autopaintLines
          text: "Autopaint for Lines"
          onToggled: {
            root.autopaintLines = checked
            root.statusBanner = "Autopaint for Lines: " + (checked ? "ON" : "OFF")
          }
        }
      }

      // Shared bottom palette swatch row ("colors")
      Row {
        width: parent.width
        spacing: 4
        Repeater {
          model: ["#000000", "#FFFFFF", "#D44D2B", "#2D7A4D", "#2B6CB0", "#E8B931", "#8F4A73"]
          delegate: Rectangle {
            width: 28
            height: 24
            color: modelData
            border.color: "#121212"
            border.width: 1
            MouseArea {
              anchors.fill: parent
              onClicked: {
                appStudio.brushColor = modelData
                root.statusBanner = "Color: " + modelData
              }
            }
          }
        }
      }
    }
  }

}

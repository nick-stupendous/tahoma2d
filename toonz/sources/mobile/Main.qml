import QtQuick
import QtQuick.Controls
import TahomaMobile 1.0

ApplicationWindow {
  id: root
  visible: true
  width: 412
  height: 915
  color: "#FFFDF7"
  title: "Tahoma2D Mobile"

  property bool stripOpen: false
  property bool paletteOpen: false
  property string toastText: ""
  readonly property var swatches: [
    "#23212C",
    "#FF6B4A",
    "#2A9D8F",
    "#3A86FF",
    "#E9C46A",
    "#9B5DE5"
  ]

  function showToast(msg) {
    toastText = msg
    toastTimer.restart()
  }

  Timer {
    id: toastTimer
    interval: 1500
    onTriggered: root.toastText = ""
  }

  SheetItem {
    id: sheet
    anchors.fill: parent
    studio: studio

    MultiPointTouchArea {
      anchors.fill: parent
      minimumTouchPoints: 1
      maximumTouchPoints: 3
      onPressed: (points) => {
        if (points.length === 1)
          studio.beginStroke(points[0].x, points[0].y)
        else if (points.length === 2)
          studio.undo()
        else if (points.length === 3)
          studio.redo()
      }
      onUpdated: (points) => {
        if (points.length === 1)
          studio.appendPoint(points[0].x, points[0].y)
      }
      onReleased: (points) => {
        if (points.length === 1)
          studio.endStroke()
      }
    }
  }

  Rectangle {
    id: statusToast
    visible: root.toastText.length > 0
    anchors.top: parent.top
    anchors.topMargin: 20
    anchors.horizontalCenter: parent.horizontalCenter
    height: 36
    width: toastLabel.implicitWidth + 28
    radius: 18
    color: "#23212C"

    Text {
      id: toastLabel
      anchors.centerIn: parent
      text: root.toastText
      color: "#FFFDF7"
      font.bold: true
    }
  }

  Rectangle {
    id: swatchBar
    visible: root.paletteOpen
    height: 50
    width: swatchRow.implicitWidth + 24
    radius: 25
    color: "#F3EFE4"
    border.color: "#23212C"
    border.width: 2
    anchors.right: parent.right
    anchors.rightMargin: 18
    anchors.bottom: thumbPill.top
    anchors.bottomMargin: 10

    Row {
      id: swatchRow
      anchors.centerIn: parent
      spacing: 10

      Repeater {
        model: root.swatches
        delegate: Rectangle {
          width: 30
          height: 30
          radius: 15
          color: modelData
          border.color: studio.brushColor.toString() === modelData ? "#23212C" : "#FFFDF7"
          border.width: studio.brushColor.toString() === modelData ? 3 : 2

          MouseArea {
            anchors.fill: parent
            onClicked: {
              studio.brushColor = modelData
              studio.activeTool = "brush"
              root.paletteOpen = false
            }
          }
        }
      }
    }
  }

  Rectangle {
    id: thumbPill
    height: 58
    width: pillRow.implicitWidth + 24
    radius: 29
    color: "#23212C"
    anchors.right: parent.right
    anchors.rightMargin: 14
    anchors.bottom: flipbookDrawer.top
    anchors.bottomMargin: 14

    Behavior on anchors.bottomMargin {
      SpringAnimation { spring: 4.5; damping: 0.35 }
    }

    Row {
      id: pillRow
      anchors.centerIn: parent
      spacing: 6

      Rectangle {
        width: 30
        height: 30
        radius: 15
        anchors.verticalCenter: parent.verticalCenter
        color: studio.brushColor
        border.color: "#FFFDF7"
        border.width: 2

        MouseArea {
          anchors.fill: parent
          onClicked: root.paletteOpen = !root.paletteOpen
        }
      }

      Button {
        text: studio.activeTool === "brush" ? "Ink*" : "Ink"
        onClicked: studio.activeTool = "brush"
      }
      Button {
        text: studio.activeTool === "eraser" ? "Erase*" : "Erase"
        onClicked: studio.activeTool = "eraser"
      }
      Button {
        text: studio.onionSkin ? "Ghost*" : "Ghost"
        onClicked: studio.onionSkin = !studio.onionSkin
      }
      Button {
        text: studio.playing ? "Stop" : "Play"
        onClicked: studio.togglePlay()
      }
      Button {
        text: "F" + (studio.currentFrame + 1)
        onClicked: root.stripOpen = !root.stripOpen
      }
    }
  }

  Rectangle {
    id: flipbookDrawer
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: root.stripOpen ? 148 : 18
    color: "#F3EFE4"
    radius: 20

    Behavior on height {
      SpringAnimation { spring: 4.2; damping: 0.38 }
    }

    Column {
      anchors.centerIn: parent
      spacing: 8
      visible: root.stripOpen

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10

        Repeater {
          model: studio.frameCount
          delegate: Rectangle {
            width: 52
            height: 62
            radius: 12
            color: index === studio.currentFrame ? "#FF6B4A" : "#FFFDF7"
            border.color: "#23212C"
            border.width: 2

            Text {
              anchors.centerIn: parent
              text: index + 1
              color: index === studio.currentFrame ? "#FFFDF7" : "#23212C"
              font.bold: true
            }

            MouseArea {
              anchors.fill: parent
              onClicked: studio.currentFrame = index
            }
          }
        }

        Button {
          text: "+"
          onClicked: studio.addFrame()
        }
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12

        Button {
          text: "Save .tnz"
          onClicked: root.showToast(studio.saveScene() ? "Saved .tnz" : "Save failed")
        }
        Button {
          text: "Open .tnz"
          onClicked: root.showToast(studio.loadScene(studio.scenePath) ? "Opened .tnz" : "No saved .tnz")
        }
      }
    }
  }
}

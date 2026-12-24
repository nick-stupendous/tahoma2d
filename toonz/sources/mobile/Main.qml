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
    id: thumbPill
    height: 58
    width: pillRow.implicitWidth + 28
    radius: 29
    color: "#23212C"
    anchors.right: parent.right
    anchors.rightMargin: 18
    anchors.bottom: flipbookDrawer.top
    anchors.bottomMargin: 14

    Behavior on anchors.bottomMargin {
      SpringAnimation { spring: 4.5; damping: 0.35 }
    }

    Row {
      id: pillRow
      anchors.centerIn: parent
      spacing: 12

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
    height: root.stripOpen ? 104 : 18
    color: "#F3EFE4"
    radius: 20

    Behavior on height {
      SpringAnimation { spring: 4.2; damping: 0.38 }
    }

    Row {
      anchors.centerIn: parent
      spacing: 10
      visible: root.stripOpen

      Repeater {
        model: studio.frameCount
        delegate: Rectangle {
          width: 58
          height: 70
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
  }
}

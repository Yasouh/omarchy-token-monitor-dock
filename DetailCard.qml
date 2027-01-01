import QtQuick
import qs.Commons
import qs.Commons as Commons

// Rounded frosted detail card with a curved tail pointing at the hovered rail
// cell, matching Token Monitor's Windows/macOS Edge Dock bubbleCommands().
Item {
  id: card

  property string side: "left"            // "left" or "right"
  property string mode: "none"            // "none" | "provider" | "usage"
  property var providerData: null
  property var statsData: ({})
  property var strings: null
  property bool warnColors: true
  property bool showSubscriptions: true
  property real tailCenterY: height / 2
  property bool cardShown: false
  property bool hovered: cardMouse.containsMouse

  signal openRequested()
  signal hoverChanged(bool isHovered)

  readonly property real tailDepth: 11
  readonly property real cardRadius: 16
  readonly property real bodyWidth: 344
  readonly property real cardPad: 15
  readonly property real neckHalf: 13
  readonly property bool isLeft: side === "left"
  readonly property real bodyX: isLeft ? tailDepth : 0
  readonly property real contentHeight: mode === "provider" ? providerCol.implicitHeight : usageCol.implicitHeight

  implicitWidth: bodyWidth + tailDepth
  implicitHeight: Math.max(96, Math.ceil(contentHeight + cardPad * 2))

  width: implicitWidth
  height: implicitHeight

  opacity: cardShown ? 1 : 0
  scale: cardShown ? 1 : 0.97
  transformOrigin: isLeft ? Item.Left : Item.Right
  visible: opacity > 0.01

  Behavior on opacity {
    NumberAnimation {
      duration: Style.duration(card.cardShown ? 160 : 110)
      easing.type: Easing.OutCubic
    }
  }
  Behavior on scale {
    NumberAnimation {
      duration: Style.duration(card.cardShown ? 180 : 110)
      easing.type: Easing.Bezier
      easing.bezierCurve: Style.easeOut
    }
  }

  onWidthChanged: bgCanvas.requestPaint()
  onHeightChanged: bgCanvas.requestPaint()
  onSideChanged: bgCanvas.requestPaint()
  onTailCenterYChanged: bgCanvas.requestPaint()
  onModeChanged: bgCanvas.requestPaint()

  function t(key) {
    return strings ? strings.t(key) : key
  }

  function tn(key, count) {
    return strings ? strings.tn(key, count) : key
  }

  function barColorFor(pct, baseColor) {
    if (warnColors) {
      if (pct <= 10) return "#EF4444"
      if (pct <= 25) return "#F59E0B"
    }
    return baseColor || "#4F8BFF"
  }

  function mapPt(px, py) {
    // Geometry drawn for right-facing tail (body at 0..bodyWidth, tip at width-1)
    // and mirrored horizontally when the dock sits on the left edge.
    return isLeft ? (width - px) : px
  }

  Canvas {
    id: bgCanvas
    anchors.fill: parent
    Component.onCompleted: requestPaint()

    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      var w = width
      var h = height
      if (w <= 20 || h <= 20) return

      var ARC = 0.44771525
      var bw = card.bodyWidth
      var r = Math.max(0, Math.min(card.cardRadius, h / 2, bw / 2))
      var tipX = Math.max(bw, w - 1)
      var neck = Math.min(card.neckHalf, Math.max(6, (h - r * 2) / 2))
      var ty = Math.max(r + neck, Math.min(h - r - neck, card.tailCenterY))

      function x(v) { return card.isLeft ? (w - v) : v }

      ctx.beginPath()
      ctx.moveTo(x(r), 0)
      ctx.lineTo(x(bw - r), 0)
      ctx.bezierCurveTo(x(bw - r * ARC), 0, x(bw), r * ARC, x(bw), r)
      ctx.lineTo(x(bw), ty - neck)
      ctx.bezierCurveTo(x(bw), ty - neck * 0.42, x(tipX - 3), ty - 1.5, x(tipX), ty)
      ctx.bezierCurveTo(x(tipX - 3), ty + 1.5, x(bw), ty + neck * 0.42, x(bw), ty + neck)
      ctx.lineTo(x(bw), h - r)
      ctx.bezierCurveTo(x(bw), h - r * ARC, x(bw - r * ARC), h, x(bw - r), h)
      ctx.lineTo(x(r), h)
      ctx.bezierCurveTo(x(r * ARC), h, x(0), h - r * ARC, x(0), h - r)
      ctx.lineTo(x(0), r)
      ctx.bezierCurveTo(x(0), r * ARC, x(r * ARC), 0, x(r), 0)
      ctx.closePath()

      ctx.fillStyle = "rgba(15, 18, 24, 0.88)"
      ctx.fill()
      ctx.lineWidth = 1
      ctx.strokeStyle = "rgba(255, 255, 255, 0.17)"
      ctx.stroke()
    }
  }

  MouseArea {
    id: cardMouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onContainsMouseChanged: card.hoverChanged(containsMouse)
    onClicked: card.openRequested()
  }

  // ---- Provider Detail Content ----
  Column {
    id: providerCol
    visible: card.mode === "provider" && !!card.providerData
    x: card.bodyX + card.cardPad
    y: card.cardPad
    width: card.bodyWidth - card.cardPad * 2
    spacing: 9

    // Header: glyph + name + account count
    Item {
      width: parent.width
      height: 24

      Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        ProviderGlyph {
          width: 18
          height: 18
          anchors.verticalCenter: parent.verticalCenter
          glyphId: card.providerData ? String(card.providerData.id || "") : ""
          strokeColor: card.providerData ? String(card.providerData.color || "#FFFFFF") : "#FFFFFF"
        }

        Text {
          textFormat: Text.PlainText
          text: card.providerData ? String(card.providerData.name || "") : ""
          color: "#F3F4F6"
          font.family: Style.font.family
          font.pixelSize: 15
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: {
          var cnt = card.providerData ? Number(card.providerData.accountCount || 0) : 0
          return card.tn("card.accounts", cnt).arg(Commons.I18n.formatNumber(cnt))
        }
        color: "#9CA3AF"
        font.family: Style.font.family
        font.pixelSize: 12
      }
    }

    // Account blocks
    Repeater {
      model: (card.providerData && card.providerData.accounts) ? card.providerData.accounts : []

      Column {
        required property var modelData
        required property int index
        width: providerCol.width
        spacing: 5

        // Divider between accounts
        Rectangle {
          visible: index > 0
          width: parent.width
          height: 1
          color: Qt.rgba(1, 1, 1, 0.08)
        }

        Item {
          visible: index > 0
          width: 1
          height: 1
        }

        // Email + active check + plan badge
        Item {
          width: parent.width
          height: 18

          Row {
            anchors.left: parent.left
            anchors.right: planTxt.visible ? planTxt.left : parent.right
            anchors.rightMargin: planTxt.visible ? 8 : 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Text {
              textFormat: Text.PlainText
              text: String(modelData.email || "")
              color: "#F3F4F6"
              font.family: Style.font.family
              font.pixelSize: 13
              font.bold: true
              elide: Text.ElideRight
              width: Math.min(implicitWidth, parent.width - (activeMark.visible ? 18 : 0))
            }

            Text {
              id: activeMark
              visible: modelData.active === true
              textFormat: Text.PlainText
              text: "✓"
              color: "#34D399"
              font.family: Style.font.family
              font.pixelSize: 12
              font.bold: true
              anchors.verticalCenter: parent.verticalCenter
            }
          }

          Text {
            id: planTxt
            visible: String(modelData.plan || "").length > 0
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: String(modelData.plan || "")
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: 12
          }
        }

        Text {
          visible: String(modelData.updatedAgo || "").length > 0
          width: parent.width
          textFormat: Text.PlainText
          text: card.t("card.updated").arg(String(modelData.updatedAgo || ""))
          color: "#8B93A3"
          font.family: Style.font.family
          font.pixelSize: 11
        }

        // Quota windows in a clean 2-column grid (matches Token Monitor edge-dock.png)
        Grid {
          width: parent.width
          columns: 2
          columnSpacing: 12
          rowSpacing: 8

          Repeater {
            model: modelData.windows || []

            Column {
              required property var modelData
              width: (providerCol.width - 12) / 2
              spacing: 3

              Item {
                width: parent.width
                height: 14

                Text {
                  anchors.left: parent.left
                  anchors.right: pctRight.left
                  anchors.rightMargin: 4
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  text: String(modelData.label || "")
                  color: "#CBD5E1"
                  font.family: Style.font.family
                  font.pixelSize: 10
                  elide: Text.ElideRight
                }

                Text {
                  id: pctRight
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  text: String(modelData.percent || 0) + "%"
                  color: (card.warnColors && Number(modelData.percent || 0) <= 10) ? "#FCA5A5" : "#F3F4F6"
                  font.family: Style.font.family
                  font.pixelSize: 10
                  font.bold: true
                }
              }

              // Progress bar track
              Rectangle {
                width: parent.width
                height: 6
                radius: 3
                color: Qt.rgba(1, 1, 1, 0.10)

                Rectangle {
                  height: parent.height
                  radius: 3
                  width: Math.max(Number(modelData.percent || 0) > 0 ? 4 : 0, parent.width * Math.max(0, Math.min(100, Number(modelData.percent || 0))) / 100)
                  color: card.barColorFor(Number(modelData.percent || 0), card.providerData ? String(card.providerData.color || "#4F8BFF") : "#4F8BFF")
                }
              }

              Text {
                visible: String(modelData.resetIn || "").length > 0
                width: parent.width
                textFormat: Text.PlainText
                text: card.t("card.reset").arg(String(modelData.resetIn || ""))
                color: "#7C8596"
                font.family: Style.font.family
                font.pixelSize: 9
                elide: Text.ElideRight
              }
            }
          }
        }
      }
    }

    Text {
      visible: card.statsData && card.statsData.online === false
      width: parent.width
      textFormat: Text.PlainText
      text: card.t("card.offline")
      color: "#FBBF24"
      font.family: Style.font.family
      font.pixelSize: 11
    }
  }

  // ---- Usage & Sessions Detail Content ----
  Column {
    id: usageCol
    visible: card.mode === "usage"
    x: card.bodyX + card.cardPad
    y: card.cardPad
    width: card.bodyWidth - card.cardPad * 2
    spacing: 11

    // Header
    Item {
      width: parent.width
      height: 22

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: card.t("card.sessions")
        color: "#F3F4F6"
        font.family: Style.font.family
        font.pixelSize: 15
        font.bold: true
      }

      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Rectangle {
          visible: Number((card.statsData && card.statsData.runningSessions) || 0) > 0
          width: 7
          height: 7
          radius: 3.5
          color: "#34D399"
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          textFormat: Text.PlainText
          text: {
            var r = Number((card.statsData && card.statsData.runningSessions) || 0)
            return card.t("card.running").arg(Commons.I18n.formatNumber(r))
          }
          color: "#9CA3AF"
          font.family: Style.font.family
          font.pixelSize: 12
          anchors.verticalCenter: parent.verticalCenter
        }
      }
    }

    // Sessions list
    Column {
      width: parent.width
      spacing: 9

      Text {
        visible: !card.statsData || !card.statsData.sessions || card.statsData.sessions.length === 0
        width: parent.width
        textFormat: Text.PlainText
        text: card.t("card.noSessions")
        color: "#8B93A3"
        font.family: Style.font.family
        font.pixelSize: 12
      }

      Repeater {
        model: (card.statsData && card.statsData.sessions) ? card.statsData.sessions : []

        Row {
          required property var modelData
          width: usageCol.width
          spacing: 8

          // Left indicator dot / glyph
          Rectangle {
            width: 7
            height: 7
            radius: 3.5
            y: 5
            color: modelData.running ? "#4F8BFF" : Qt.rgba(1, 1, 1, 0.25)
          }

          Column {
            width: parent.width - 76
            spacing: 1

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: String(modelData.title || "")
              color: "#F3F4F6"
              font.family: Style.font.family
              font.pixelSize: 12
              font.bold: true
              elide: Text.ElideRight
            }

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: {
                var meta = String(modelData.meta || "")
                var ago = String(modelData.ago || "")
                return ago ? (meta + " · " + ago) : meta
              }
              color: "#8B93A3"
              font.family: Style.font.family
              font.pixelSize: 11
              elide: Text.ElideRight
            }
          }

          Text {
            width: 52
            horizontalAlignment: Text.AlignRight
            textFormat: Text.PlainText
            text: String(modelData.tokensLabel || "0")
            color: "#F3F4F6"
            font.family: Style.font.family
            font.pixelSize: 12
            font.bold: true
          }
        }
      }
    }

    // Two summary tiles: Today & This month (matches edge-dock.png bottom)
    Row {
      width: parent.width
      spacing: 8

      Rectangle {
        width: (parent.width - 8) / 2
        height: 62
        radius: 10
        color: Qt.rgba(1, 1, 1, 0.06)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.09)

        Column {
          anchors.fill: parent
          anchors.margins: 10
          spacing: 1

          Text {
            textFormat: Text.PlainText
            text: card.t("card.today")
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: 11
          }
          Text {
            textFormat: Text.PlainText
            text: (card.statsData && card.statsData.today) ? String(card.statsData.today.tokensLabel || "0") : "0"
            color: "#F9FAFB"
            font.family: Style.font.family
            font.pixelSize: 15
            font.bold: true
          }
          Text {
            textFormat: Text.PlainText
            text: (card.statsData && card.statsData.today) ? String(card.statsData.today.costLabel || "$0") : "$0"
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: 11
          }
        }
      }

      Rectangle {
        width: (parent.width - 8) / 2
        height: 62
        radius: 10
        color: Qt.rgba(1, 1, 1, 0.06)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.09)

        Column {
          anchors.fill: parent
          anchors.margins: 10
          spacing: 1

          Text {
            textFormat: Text.PlainText
            text: card.t("card.thisMonth")
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: 11
          }
          Text {
            textFormat: Text.PlainText
            text: (card.statsData && card.statsData.month) ? String(card.statsData.month.tokensLabel || "0") : "0"
            color: "#F9FAFB"
            font.family: Style.font.family
            font.pixelSize: 15
            font.bold: true
          }
          Text {
            textFormat: Text.PlainText
            text: (card.statsData && card.statsData.month) ? String(card.statsData.month.costLabel || "$0") : "$0"
            color: "#9CA3AF"
            font.family: Style.font.family
            font.pixelSize: 11
          }
        }
      }
    }

    // Subscriptions (up to 4 active accounts: price & next payment date)
    Column {
      visible: card.showSubscriptions && card.statsData && card.statsData.subscriptions && card.statsData.subscriptions.length > 0
      width: parent.width
      spacing: 7

      Rectangle {
        width: parent.width
        height: 1
        color: Qt.rgba(1, 1, 1, 0.08)
      }

      Item {
        width: parent.width
        height: 18

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: card.t("card.subscriptions")
          color: "#F3F4F6"
          font.family: Style.font.family
          font.pixelSize: 12
          font.bold: true
        }

        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: {
            var cnt = (card.statsData && card.statsData.subscriptions) ? card.statsData.subscriptions.length : 0
            return card.tn("card.accounts", cnt).arg(Commons.I18n.formatNumber(cnt))
          }
          color: "#9CA3AF"
          font.family: Style.font.family
          font.pixelSize: 11
        }
      }

      Repeater {
        model: (card.statsData && card.statsData.subscriptions) ? card.statsData.subscriptions : []

        Item {
          required property var modelData
          width: parent.width
          height: 30

          Column {
            anchors.left: parent.left
            anchors.right: subRight.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Row {
              width: parent.width
              spacing: 4

              Text {
                textFormat: Text.PlainText
                text: String(modelData.account || "")
                color: "#E5E7EB"
                font.family: Style.font.family
                font.pixelSize: 11
                font.bold: true
                elide: Text.ElideRight
                width: Math.min(implicitWidth, parent.width - (subActive.visible ? 14 : 0))
              }

              Text {
                id: subActive
                visible: modelData.active === true
                textFormat: Text.PlainText
                text: "✓"
                color: "#34D399"
                font.family: Style.font.family
                font.pixelSize: 10
                font.bold: true
                anchors.verticalCenter: parent.verticalCenter
              }
            }

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: {
                var days = Number(modelData.daysUntil || 0)
                var due = days === 0 ? card.t("card.todayDue")
                  : days === 1 ? card.t("card.tomorrowDue")
                  : card.t("card.nextPay").arg(String(modelData.nextDate || ""))
                var p = String(modelData.plan || "")
                return p ? (p + " · " + due) : due
              }
              color: Number(modelData.daysUntil || 0) <= 1 ? "#FCD34D" : "#8B93A3"
              font.family: Style.font.family
              font.pixelSize: 10
              elide: Text.ElideRight
            }
          }

          Column {
            id: subRight
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
              anchors.right: parent.right
              textFormat: Text.PlainText
              text: String(modelData.amountLabel || "")
              color: "#F3F4F6"
              font.family: Style.font.family
              font.pixelSize: 11
              font.bold: true
            }

            Text {
              anchors.right: parent.right
              textFormat: Text.PlainText
              text: String(modelData.nextDate || "")
              color: "#7C8596"
              font.family: Style.font.family
              font.pixelSize: 10
            }
          }
        }
      }
    }

    Text {
      visible: card.statsData && card.statsData.online === false
      width: parent.width
      textFormat: Text.PlainText
      text: card.t("card.offline")
      color: "#FBBF24"
      font.family: Style.font.family
      font.pixelSize: 11
    }
  }
}

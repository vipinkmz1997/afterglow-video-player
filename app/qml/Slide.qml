import QtQuick
// Slider. `value` is owned by the caller; `moved` reports what the person asked for.
Item {
    id: r
    property real from: 0
    property real to: 1
    property real value: 0
    property real mark: NaN          // resting point; double-click returns here
    property real stepBy: 0
    property color fill: "white"
    property bool fat: hover.hovered || drag.active
    signal moved(real v)
    implicitHeight: 26; height: 26
    activeFocusOnTab: true
    function at(x) { let v = from + Math.max(0, Math.min(1, (x - 7) / (width - 14))) * (to - from); return stepBy ? Math.round(v / stepBy) * stepBy : v }
    readonly property real f: Math.max(0, Math.min(1, (value - from) / (to - from)))
    readonly property real f0: isNaN(mark) || from >= 0 ? 0 : (mark - from) / (to - from)
    Keys.onLeftPressed: moved(Math.max(from, value - (stepBy || (to - from) / 20)))
    Keys.onRightPressed: moved(Math.min(to, value + (stepBy || (to - from) / 20)))
    Rectangle { x: 7; width: parent.width - 14; anchors.verticalCenter: parent.verticalCenter; height: 4; radius: 2; color: "#33ffffff" }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; height: 4; radius: 2; color: r.fill; x: 7 + Math.min(r.f, r.f0) * (r.width - 14); width: Math.abs(r.f - r.f0) * (r.width - 14) }
    Rectangle {
        width: 14; height: 14; radius: 7; color: "white"; x: r.f * (r.width - 14); anchors.verticalCenter: parent.verticalCenter
        scale: r.fat ? 1 : .72; Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        border.width: r.activeFocus ? 2 : 0; border.color: win.accent
    }
    Hover { id: hover }
    DragHandler { id: drag; target: null; yAxis.enabled: false; dragThreshold: 0; onCentroidChanged: if (active) r.moved(r.at(centroid.position.x)) }
    TapHandler { gesturePolicy: TapHandler.DragThreshold; onTapped: (e) => r.moved(r.at(e.position.x)); onDoubleTapped: if (!isNaN(r.mark)) r.moved(r.mark) }
}

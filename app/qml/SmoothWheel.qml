import QtQuick
WheelHandler {
    id: w
    required property Flickable view
    property real goal: 0
    signal touched()
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: (e) => {
        touched()
        const lo = view.originY, hi = Math.max(lo, view.originY + view.contentHeight - view.height)
        if (e.pixelDelta.y) { view.contentY = Math.max(lo, Math.min(hi, view.contentY - e.pixelDelta.y)); return }
        if (!glide.running) goal = view.contentY
        goal = Math.max(lo, Math.min(hi, goal - e.angleDelta.y * 1.3)); glide.from = view.contentY; glide.to = goal; glide.restart()
    }
    property NumberAnimation glide: NumberAnimation { target: w.view; property: "contentY"; duration: 340; easing.type: Easing.OutQuint }
}

import QtQuick

MouseArea {
    id: grip

    required property bool fromLeft
    required property bool fromTop
    required property Item sizeSource
    property point startPoint
    property size startSize
    property real previewWidth
    property real previewHeight

    signal resizeStarted()
    signal resizeCanceled()
    signal resizeCommitted(real width, real height)

    anchors.left: fromLeft ? parent.left : undefined
    anchors.right: fromLeft ? undefined : parent.right
    anchors.top: fromTop ? parent.top : undefined
    anchors.bottom: fromTop ? undefined : parent.bottom
    width: 14
    height: 14

    hoverEnabled: true
    cursorShape: fromLeft === fromTop ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor
    function beginResize(point, size) {
        startPoint = point
        startSize = size
        previewWidth = size.width
        previewHeight = size.height
    }

    function updateResize(point) {
        previewWidth = startSize.width + (point.x - startPoint.x) * (fromLeft ? -1 : 1)
        previewHeight = startSize.height + (point.y - startPoint.y) * (fromTop ? -1 : 1)
    }

    onPressed: mouse => {
        beginResize(mapToGlobal(mouse.x, mouse.y), Qt.size(sizeSource.width, sizeSource.height))
        resizeStarted()
    }
    onPositionChanged: mouse => {
        if (pressed)
            updateResize(mapToGlobal(mouse.x, mouse.y))
    }
    onReleased: resizeCommitted(previewWidth, previewHeight)
    onCanceled: resizeCanceled()
}

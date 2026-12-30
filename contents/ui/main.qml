import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    // Add new backgrounds here (file name without .qml)
    // TODO: make Sea and flowfield interactive, (SEA will have a lighthouse that follows the mouse)
    // FlowField tbd
    readonly property var backgrounds: ["Fade", "Rings", "Flowers", "Sea", "FlowField"]
    readonly property int current: root.configuration.Background % backgrounds.length

    property real mx: -1000
    property real my: -1000

    Rectangle { anchors.fill: parent; color: "black" }

    Loader {
        anchors.fill: parent
        source: "backgrounds/" + root.backgrounds[root.current] + ".qml"
        onLoaded: {
            item.mx = Qt.binding(() => root.mx)
            item.my = Qt.binding(() => root.my)
        }
    }

    HoverHandler {
        id: hover
        parent: root.Window.contentItem
        onPointChanged: {
            const p = root.mapFromItem(hover.parent, point.position.x, point.position.y)
            root.mx = p.x
            root.my = p.y
        }
    }
}

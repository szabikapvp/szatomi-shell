import QtQuick
import QtQuick.Layouts
import "../../components"
import qs.old.config
import qs.services

Item {
    id: root

    property color color: Colors.text

    Layout.preferredWidth: Settings.px(18)
    Layout.preferredHeight: Settings.px(18)
    Layout.alignment: Qt.AlignVCenter

    Icon {
        icon: Network.icon
        color: root.color
    }
}
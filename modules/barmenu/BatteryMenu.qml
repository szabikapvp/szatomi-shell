import QtQuick

import qs.components
import qs.config
import qs.services

MenuPage {
    Row {
        StyledText { kind: "num"; text: Battery.level; color: Battery.critical ? Colors.plain.errorText : Colors.text }
        StyledText { kind: "num"; quiet: true; text: "%" }
    }
    DotRow { value: Battery.level / 100; color: Battery.critical ? Colors.error : Colors.text }
    StyledText { visible: text != ""; text: Battery.status }
    Choice { room: parent.width; options: Power.profiles; current: Power.profile; onPicked: value => Power.setProfile(value); focus: true }
}

import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    Group {
        visible: Battery.available
        title: "Battery"
        spacing: Settings.space2
        Row {
            spacing: Settings.space3
            StyledText { kind: "h2"; text: Battery.level + "%" }
            StyledText { anchors.verticalCenter: parent.verticalCenter; quiet: true; text: Battery.status }
        }
        DotRow { count: 20; value: Battery.level / 100; color: Battery.critical ? Colors.error : Colors.text }
    }
    Group {
        title: "Performance"
        SetRow {
            id: profile
            label: "Profile"
            detail: ({ quiet: "Slower and quieter. Nothing in the shell moves.", balanced: "As fast as needed.", performance: "As fast as it can, and louder." })[Power.profile]
            Choice { room: profile.width; options: Power.profiles; current: Power.profile; onPicked: value => Power.setProfile(value) }
        }
    }
    Groups { page: "lock"; only: ["When nobody is there"] }
}

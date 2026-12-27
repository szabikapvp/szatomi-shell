import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    Groups { page: "input" }
    Group {
        title: "Try it"
        Field { width: parent.width; hint: "Type here" }
    }
}

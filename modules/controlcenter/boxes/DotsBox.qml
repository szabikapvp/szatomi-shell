import QtQuick

import qs.config
import "../../bar"

// Only the moving dots
Box {
    id: root
    on: true
    acts: false
    contentItem: Item {
        MusicDots { anchors.centerIn: parent; dot: root.h > 1 ? 14 : 6; gap: root.h > 1 ? 4 : 2; columns: root.w == 1 ? 5 : root.h > 1 ? 7 : 16; rows: root.h > 1 ? 7 : 6; color: Colors.black.text }
    }
}

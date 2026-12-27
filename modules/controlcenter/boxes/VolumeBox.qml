import QtQuick

import qs.services

FillBox {
    name: "Volume"
    glyph: Audio.icon
    value: Audio.isMuted ? 0 : Audio.level / 100
    page: "audio"
    onMoved: value => { if (Audio.isMuted) Audio.toggleMute(); Audio.setLevel(value * 100) }
    onSwitched: Audio.toggleMute()
}

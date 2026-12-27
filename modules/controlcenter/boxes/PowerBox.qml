import QtQuick

import qs.services

SwitchBox { glyph: "power"; name: "Power"; onSwitched: { done(); Shortcuts.triggered("power") } }

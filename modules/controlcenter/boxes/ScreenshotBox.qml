import QtQuick

import qs.services

SwitchBox { glyph: "screenshot"; name: "Screenshot"; onSwitched: { done(); Shortcuts.triggered("screenshot") } }

import QtQuick

import qs.services

SwitchBox { glyph: "settings"; name: "Settings"; onSwitched: { Panels.settings(""); done() } }

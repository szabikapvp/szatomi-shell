import QtQuick

import qs.services

ValueBox { name: h > 1 && Battery.status != "" ? Battery.status : "Battery"; glyph: "battery-5"; number: Battery.level; part: Battery.level / 100; alarming: Battery.critical; page: "power" }

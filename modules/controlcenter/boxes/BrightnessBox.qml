import QtQuick

import qs.services

FillBox { name: "Brightness"; glyph: "weather-sunny"; value: Brightness.level / 100; onMoved: value => Brightness.setLevel(value * 100) }

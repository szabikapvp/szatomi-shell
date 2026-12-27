import QtQuick

import qs.services

ValueBox { name: "Memory"; glyph: "ram"; number: Memory.usage; values: Memory.history; page: "load" }

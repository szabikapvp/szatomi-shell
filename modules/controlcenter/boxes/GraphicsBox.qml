import QtQuick

import qs.services

ValueBox { name: "Graphics"; glyph: "cube"; number: Gpu.usage; values: Gpu.history; page: "load" }

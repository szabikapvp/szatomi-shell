import QtQuick

import qs.services

ValueBox { name: "Disk"; glyph: "hard-drive"; number: Disk.usage; part: Disk.usage / 100; alarming: Disk.usage >= 95; page: "storage" }

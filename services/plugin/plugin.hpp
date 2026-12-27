#pragma once

#include <hyprland/src/plugins/PluginAPI.hpp>

inline HANDLE PHANDLE = nullptr;

namespace Autoclicker {
    void init();
    void exit();
}

namespace Titlebars {
    void init();
    void exit();
}

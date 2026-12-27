// The shell's Hyprland plugin: what the shell can't do from outside. The autoclicker clicks windows in the background,
// and floating windows get a title bar

#include "plugin.hpp"

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    if (std::string{__hyprland_api_get_hash()} != __hyprland_api_get_client_hash())
        throw std::runtime_error("[szatomi] built for a different Hyprland, rebuild it");

    Autoclicker::init();
    Titlebars::init();
    return {"szatomi", "The autoclicker and title bars of the szatomi shell", "szabikapvp", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    Titlebars::exit();
    Autoclicker::exit();
}

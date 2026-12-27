# What the shell needs, for install/setup.sh. Names differ between the two families
arch=(
    git curl python hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk quickshell
    qt6-svg qt6-multimedia qt6-multimedia-ffmpeg ffmpeg kconfig
    kitty dolphin wl-clipboard grim slurp imagemagick zbar tesseract tesseract-data-eng gpu-screen-recorder
    pipewire pipewire-audio pipewire-pulse wireplumber playerctl networkmanager bluez bluez-utils upower power-profiles-daemon
    brightnessctl ddcutil fd fontconfig glib2 xdg-utils noto-fonts noto-fonts-cjk noto-fonts-emoji
    gcc pkgconf pacman-contrib
)
fedora=(
    git curl python3 hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk quickshell
    qt6-qtsvg qt6-qtmultimedia ffmpeg-free kf6-kconfig
    kitty dolphin wl-clipboard grim slurp ImageMagick zbar tesseract gpu-screen-recorder
    pipewire pipewire-utils pipewire-pulseaudio wireplumber playerctl NetworkManager NetworkManager-wifi bluez upower power-profiles-daemon
    brightnessctl ddcutil fd-find fontconfig glib2 xdg-utils google-noto-sans-fonts google-noto-sans-cjk-fonts google-noto-color-emoji-fonts
    gcc-c++ pkgconf-pkg-config hyprland-devel cairo-devel libinput-devel systemd-devel
)
# Text in screenshots, in English and in every language this computer is set to or has a keyboard for
declare -A words=(
    [hu]=hun [de]=deu [at]=deu [ch]=deu [fr]=fra [be]=fra [es]=spa [latam]=spa [it]=ita [pl]=pol [pt]=por [br]=por [cs]=ces [cz]=ces
    [sk]=slk [ro]=ron [nl]=nld [sv]=swe [se]=swe [uk]=ukr [ua]=ukr [ru]=rus [da]=dan [dk]=dan [nb]=nor [nn]=nor [no]=nor [fi]=fin
    [hr]=hrv [sl]=slv [si]=slv [sr]=srp [rs]=srp [bg]=bul [el]=ell [gr]=ell [tr]=tur [lt]=lit [lv]=lav [et]=est [ee]=est
)
languages() {
    {
        printf '%s\n' "${LANG:-}" "${LC_ALL:-}" "${LC_CTYPE:-}" "${LC_TIME:-}" "${LANGUAGE:-}" | tr ':' '\n' | sed 's/[_.@].*//'
        localectl status 2> /dev/null | sed -n 's/.*X11 Layout: *//p' | tr ',' '\n'
        sed -n 's/^ *kb_layout *= *"\([^"]*\)".*/\1/p' "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/user.lua" 2> /dev/null | tr ',' '\n'
    } | while read -r one; do [ -z "$one" ] || echo "${words[$one]:-}"; done | grep . | sort -u
}
for language in $(languages); do arch+=("tesseract-data-$language"); fedora+=("tesseract-langpack-$language"); done

# Asked about one by one
arch_phone=(kdeconnect);     fedora_phone=(kde-connect)
arch_boot=(plymouth);        fedora_boot=(plymouth)

# What doesn't work without a program. The shell hides it then
declare -A without=(
    [gpu-screen-recorder]="recording the screen" [tesseract]="copying text out of a picture" [zbarimg]="reading QR codes"
    [ddcutil]="brightness of external displays" [brightnessctl]="brightness of a laptop" [playerctl]="control by music keys"
    [powerprofilesctl]="choice of power modes" [bluetoothctl]="Bluetooth" [nmcli]="Wi-Fi and networks" [g++]="autoclicker and no title bars"
    [ffmpeg]="shrinking recordings" [magick]="reading, hiding or marking in screenshots" [wpctl]="volume"
)
# Not in Fedora itself. The recorder's own page names this place
recorder_from=brycensranch/gpu-screen-recorder-git

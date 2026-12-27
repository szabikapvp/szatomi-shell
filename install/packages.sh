# What the shell needs, for install/setup.sh. Names differ between the two families
arch=(
    git curl python hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk quickshell
    qt6-svg qt6-multimedia qt6-multimedia-ffmpeg ffmpeg kconfig
    kitty dolphin wl-clipboard grim slurp imagemagick zbar tesseract tesseract-data-eng gpu-screen-recorder
    pipewire pipewire-pulse wireplumber playerctl networkmanager bluez bluez-utils upower power-profiles-daemon
    brightnessctl ddcutil fd fontconfig glib2 xdg-utils noto-fonts noto-fonts-cjk noto-fonts-emoji
    gcc pkgconf pacman-contrib
)
fedora=(
    git curl python3 hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk quickshell
    qt6-qtsvg qt6-qtmultimedia ffmpeg-free kf6-kconfig
    kitty dolphin wl-clipboard grim slurp ImageMagick zbar tesseract gpu-screen-recorder
    pipewire pipewire-pulseaudio wireplumber playerctl NetworkManager NetworkManager-wifi bluez upower power-profiles-daemon
    brightnessctl ddcutil fd-find fontconfig glib2 xdg-utils google-noto-sans-fonts google-noto-sans-cjk-fonts google-noto-color-emoji-fonts
    gcc-c++ pkgconf-pkg-config hyprland-devel
)
# Text in screenshots, in the language of the computer too
declare -A words=([hu]=hun [de]=deu [fr]=fra [es]=spa [it]=ita [pl]=pol [pt]=por [cs]=ces [sk]=slk [ro]=ron [nl]=nld [sv]=swe [uk]=ukr [ru]=rus)
language=${words[${LANG%%_*}]:-}
if [ -n "$language" ]; then arch+=("tesseract-data-$language"); fedora+=("tesseract-langpack-$language"); fi

# Asked about one by one
arch_phone=(kdeconnect);     fedora_phone=(kde-connect)
arch_boot=(plymouth);        fedora_boot=(plymouth)

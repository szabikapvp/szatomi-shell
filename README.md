# szatomi shell

A desktop for Hyprland, made with Quickshell: the bar, the control center, every tool you need every day, the lock screen, and the Hyprland setup that goes with it. It follows the szatomi guidebook, and scales from a small laptop to a large display.

## Install

On Arch, Fedora, and what is made from them. Run it as yourself, it asks for your password when it needs it:

```sh
curl -fsSL https://raw.githubusercontent.com/szabikapvp/szatomi-shell/main/install.sh | bash
```

To read it first, or to only see what it would do:

```sh
git clone https://github.com/szabikapvp/szatomi-shell.git ~/.config/quickshell
bash ~/.config/quickshell/install/setup.sh --try
```

The installer

- installs Hyprland, Quickshell and the programs the shell uses. On Fedora, Hyprland comes from the `nett00n/hyprland` COPR.
- puts the shell in `~/.config/quickshell` and links `~/.config/hypr` and `~/.config/kitty` to the folders in it. What was there is moved beside it, with `.before-szatomi-` and the date in its name.
- says at the end what it couldn't get, and what isn't there without it.

Then log out, choose Hyprland and log in. A few questions on the first start set the rest.

**Updates** come in Settings, on the Updates page: the shell, the system and the AUR in one place. If a new version of the shell doesn't start, the last one comes back by itself.

**To take it off:** `bash ~/.config/quickshell/install/uninstall.sh`. It puts back what was there before.

## Keys

| | |
| --- | --- |
| `Super` | Control center. Start typing to search programs, files and settings, or to calculate |
| `Super Tab` | All workspaces and windows |
| `Super V`, `Super .` | Clipboard, emoji |
| `Super Shift S`, `Super Shift R`, `Super Shift C` | Screenshot, recording, pick a color |
| `Super N`, `Super T` | Note, timer and alarms |
| `Super M`, `Super W` | Music, wallpaper |
| `Super A`, `Super Shift A` | Autoclicker, start and stop it |
| `Super O`, `Super I` | Displays, settings |
| `Super L`, `Super Esc` | Lock, power menu |
| `Super Enter`, `Super E`, `Super Q` | Terminal, files, close the window |
| `Super C`, `Super` and the mouse | Let a window float, move it or change its size |

The keys of the shell can be changed in Settings, on the Shortcuts page. The side buttons of a mouse work there too.

## Your own Hyprland settings

They go into `~/.config/hypr/user.lua`. It loads last and updates never touch it. If you change `hyprland.lua` instead, updates can't be installed anymore without losing that.

```lua
hl.config({ input = { kb_layout = "us" } })
```

## Good to know

- **Music** plays the songs of a folder you choose in Settings. Playlists are lists, so no song is ever copied or moved.
- **The assistant** runs on your own computer with Ollama. Nothing is downloaded before you press "Get the assistant".
- **The autoclicker and the title bars** of floating windows come from a small Hyprland plugin in `services/plugin`. It is built on your computer when you log in, and again after an update of Hyprland. Then it is there from the next login on. Everything else works without it.
- **The login screen** isn't switched on by the installer. With greetd installed, `sudo ~/.config/quickshell/login/on.sh` does it, and `off.sh` beside it goes back.
- **The logo while the computer starts** isn't switched on by the installer either. It needs Plymouth and systemd-boot with dracut, as EndeavourOS sets it up. `sudo ~/.config/quickshell/login/boot-on.sh` does it, and stops without changing anything on other computers. The fallback entry in the boot menu stays as it was, Esc shows the text, and `boot-off.sh` goes back. After changing between light and dark for the login screen, run it again.
- **What your computer doesn't have**, like a battery or Bluetooth, doesn't show up.
- **If the lock screen ever fails**, press `Ctrl Alt F3`, log in, and run `~/.config/quickshell/scripts/lock-help.sh`.

## For changing it

| Folder | |
| --- | --- |
| `modules/` | What you see: bar, control center, settings, tools, lock screen |
| `components/` | Buttons, fields and everything else they are made of |
| `services/` | What they know: sound, network, windows, notifications |
| `config/` | Colors, sizes and all settings. `SettingsSchema.js` has every setting once |
| `values/` | The guidebook's values. They are generated, so `scripts/refresh-design.sh` replaces them |
| `docs/guidebook-notes.md` | What the guidebook doesn't say, and what the shell does there |

Fonts, icons and their licenses are in `fonts/`.

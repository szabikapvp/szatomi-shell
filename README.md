# szatomi-shell

A Quickshell desktop shell for Hyprland, with its Hyprland config.

## Install

Works on Arch-based and Fedora-based distros. Run it as your normal user; it asks for sudo when it needs it:

```sh
curl -fsSL https://raw.githubusercontent.com/szabikapvp/szatomi-shell/main/install.sh | bash
```

The installer:

- installs Hyprland 0.56+, Quickshell and everything the shell uses (on Fedora through the `nett00n/hyprland` COPR). Tools you already use, like another network manager or PulseAudio, are left alone.
- clones the shell to `~/.config/quickshell` and links `~/.config/hypr` and `~/.config/kitty` to the configs inside it.
- moves any existing `~/.config/quickshell`, `~/.config/hypr` or `~/.config/kitty` to a `.bak-<date>` folder next to it.
- optionally builds the HyprCapture plugin (Arch only, run it from inside Hyprland for this).

Then log into Hyprland.

## Update

Run the same command again.

## Your own Hyprland settings

Don't edit `hyprland.lua`, or updates will conflict with your changes. Put your overrides in `~/.config/hypr/user.lua` instead. It loads last and updates never touch it:

```lua
hl.config({ input = { kb_layout = "us" } })
```

## Autoclicker

Open it with `Super + A`, from the launcher (`>autoclicker`), or add its widget to the control center (hold the grid, then `+`). `Super + Shift + A` starts and stops it from anywhere with the last settings. Both can be changed in Settings → Input.

- **Click in** an app's window, even one on another workspace or under other windows, or on the screen.
- **Where**: click or drag on the app's live picture to aim. On the screen, clicks follow the pointer or land on a fixed point picked right on the display, without moving the pointer.
- **Button** and **speed**, from 0.1 to 1000 clicks per second.

Wayland doesn't let one app click another, so the clicks come from a small Hyprland plugin in `services/autoclicker`. The shell builds it with `g++` the first time it's needed and again after each Hyprland update. Loading a plugin makes Hyprland reload its config, which can blink the displays, so the Hyprland config's start hook loads it at login. In a session that started without it, the first start loads it. Nothing is clicked while the screen is locked, and clicks in the background wait while you hold a mouse button, so they never pull a drag away.

## Music player

Plays the songs in `~/Music/player` (change it in Settings → Audio). Open it with `Super + M`, from the launcher (`>music`, or `>songs`, `>playlist`, `>player`), or add its widget to the control center. A click on the widget plays or pauses, a right click opens the player.

- **Playlists** are the folders inside `playlists`, like `~/Music/player/playlists/christmas`. **All songs** holds everything in the music folder.
- **Library**: the button next to the title swaps the player for the songs and playlists. Type to search, Enter plays, Left and Right move between the two lists.
- **Shuffle**, and **loop** the playlist or the song: the buttons on each side of the controls. Space plays and pauses.
- **Tags and covers** come from the files. A cover can also be an image next to the song with the same name, or a `cover.jpg` in its folder. Without one, a note stands in.

Any format FFmpeg plays works: mp3, flac, opus, ogg, m4a, aac, wav and more.

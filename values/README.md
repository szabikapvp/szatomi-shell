# Value files

The same colors, sizes and times, ready for whatever you are building with. They are all written from `tokens.json`. To change one, edit it there and run `node build-tokens.mjs`.

| File | For | How to use it |
| --- | --- | --- |
| `Szatomi.qml`, `qmldir` | Quickshell and other Qt software, Qt 6.5 or newer | Copy both into a folder of the project and import that folder. Then `color: Szatomi.surface` |
| `tokens.css`, one folder up | Websites | Link it. Then `background: var(--surface)` |
| `gtk.css` | GTK 4 apps | Copy it to `~/.config/gtk-4.0/`. Dark mode needs GTK 4.20 or newer |
| `kitty/` | The terminal | Copy both files to `~/.config/kitty/`. Kitty switches between them by itself |
| `hyprland.lua` | Windows and their movement | Copy it to `~/.config/hypr/szatomi.lua` and load it at the end of `hyprland.lua` |
| `szatomi.json` | Everything else, and scripts | Colors are resolved, sizes are in px and times in ms |

## Icons

The folder `icons/`, one folder up, has every [Fluent icon](../guidebook/17-icon-list.md) in two fonts. An icon has the same character in both, so filling it in is only a change of font.

- **Websites:** link `icons/fluent.css`. Then `<i class="fi-folder"></i>`, with `fi-on` added when it is on.
- **Quickshell and other programs:** load `FluentLine.ttf` and `FluentFilled.ttf`. The character of each icon is in `names.json`: `"folder": "e4d2"` is `"\ue4d2"` in QML.

## Good to know

- `Szatomi.qml` and `tokens.css` follow light and dark mode by themselves. `Szatomi.dark = true` overrides it.
- In QML the names have no dashes: `surface-side` is `surfaceSide`. `on-inverse` is `textOnInverse`, because QML reads names that start with "on" as signals.
- `hyprland.lua` can't follow it. Other windows are 22% darker, and dark mode needs 40%. The shell can set that when the mode changes. The same goes for the pointer.
- GTK 3 apps aren't covered. They keep their own look.
- Desktops that don't tell apps whether they are light or dark need a third file for kitty: copy `light-theme.auto.conf` to `no-preference-theme.auto.conf`.
- **Movement in QML:** `Szatomi.spring`, `springPanel`, `springBounce`, `springThrow` and the two for closing hold a response in seconds and a damping. How to turn them into movement is at the end of [Motion](../guidebook/12-motion.md). Qt's own `SpringAnimation` counts in other units. Colors use `easing.type: Easing.BezierSpline` with `easing.bezierCurve: Szatomi.colorCurve`.
- **Movement in CSS:** `transition: transform var(--motion-panel)`. The spring's shape is already in it.
- **Movement in Hyprland:** its springs need version 0.55 or newer. Workspaces don't move there, because with the keyboard they change at once. A swipe with three fingers still follows your hand, but Hyprland has only one setting for both, so when you let go it will probably jump instead of glide. That isn't tried yet.

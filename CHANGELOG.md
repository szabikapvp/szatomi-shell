# What changed

The Updates page shows the part of the version it offers.

## 1.0.11

- The clipboard history no longer stops. A screenshot or another large copy could freeze it until the shell started again, and sometimes right at the start.
- A program that hangs can't hold up the history anymore, and copies made meanwhile are all kept.
- New copies are always on top, also when the computer's clock was set back.

## 1.0.10

- The bar only says you're connected with a cable when the internet really comes through one. A small computer on a USB port, like a Raspberry Pi, counted as one before.
- The name beside the Wi-Fi is always the Wi-Fi's own. It could be the name of another connection.

## 1.0.9

- OBS, Discord and other programs can show your screen. The question what they may see never opened, so they were always refused. Log out and back in once after this update.
- You can share a whole screen, a single workspace or a single window. A workspace is shared also while you are on another one.
- Without "Only this once", a program that can remember your choice doesn't ask again.
- When the display goes off and on while you type your password, the login and lock screen keep the letters you already typed. They used to stay on the screen but were left out of the check, so the right password was refused.
- After a wrong password the login screen says so, instead of "unable to send message: Connection refused (os error 111)". The login screen has its own copy of the shell, so run `sudo ~/.config/quickshell/login/on.sh` once after this update.

## 1.0.8

- Apps that run in the background are behind a "..." on the bar. It opens a panel with their icons, and the chosen one can be opened, quit, or used through its own menu. A long menu scrolls.
- The mixer in the volume panel is only as wide as its blocks.

## 1.0.7

- The extra buttons of a mouse can be shortcuts, alone or with Super, Ctrl, Alt or Shift.
- The box behind a shortcut has the same space on every side when you point at it.
- The apps on the Audio page are called Mixer now, and the music player and the system sounds have their volumes there too.
- The mixer is also in the volume panel of the bar, one click away: a block for every app with its icon. A middle click mutes.

## 1.0.5

- Copying twice from the same program keeps the second copy. The shell used to put the first one back.
- Choosing from a dropdown list no longer moves the pointer to the middle of the window.
- Two fingers sideways scroll the wallpapers and every other row that goes sideways.
- A closed audio device leaves no empty space, and one without options has no arrow.
- The lock and login screen have no boxes. The wallpaper gets darker or lighter until everything on it can be read.
- Every page of the settings has its title.
- The area of a screenshot or a recording has a white line around it.
- A click on an emoji keeps the panel open for more. Enter puts one in and closes it. What you had copied before stays copied, and emoji are no longer in the clipboard history.
- The day on the bar has three letters, the time is narrower and no longer smeared sideways, and the squares of the music have the same space on every side.

## 1.0.4

- The desktop no longer flashes for a moment after unlocking when the graphics chip is slow or asleep.
- The time, music and other texts on the bar have more space beside them, like every other button.

## 1.0.3

- The Updates page no longer offers a version that is already installed.

## 1.0.2

- Boxes in the settings have the same space on every side.
- A click on an empty part of the bar closes the open menu or the control center.
- The control center is at the edge of the screen while a wallpaper is chosen.
- The dot charts no longer flash, and the desktop doesn't show for a moment before the unlock animation.
- Dolphin follows the theme, also when other colors were chosen in its own menu.
- An update reaches the disk before the shell starts again, so a power cut can't leave empty files.

## 1.0.1

- New: every external device has a sound when it connects and disconnects: keyboards, USB sticks, speakers, displays.
- New: boxes and widgets one cell high or wide can fill a whole row or column. All sliders show their percentage.
- New: a timer has an hourglass on the bar and the stopwatch its own icon. Only recording and sharing are red.
- Recordings are in Videos/Recordings, and their time on the bar keeps counting.
- One notch of the wheel scrolls three rows in every list, also in the emoji panel.
- A new wallpaper appears without a black moment, and another icon in square dots doesn't reload the pictures.
- The screenshot tool takes the pointer at once, and never shows after picking a color.
- A floating bar is as far from everything as a window. The control center sits at the edge when there is no bar.
- The control center is only dragged by its ground, not by a box in it.
- The assistant only suggests what your computer can do.
- Many smaller things: square bar buttons, even spaces in tooltips and on the widget board, Clear all with one notification, clean slider corners.

## 1.0.0

- The whole shell is rebuilt by the szatomi guidebook: bar, control center with the launcher in it, settings, and all windows of the shell.
- New: clipboard with emoji, screenshots and recording, overview, notes, timer and alarms, an assistant on your own computer, a lock screen, a screensaver and widgets on the wallpaper.
- New: updates of the shell and the system on one page.
- New: title bars for floating windows, and photos in square dots as wallpapers.

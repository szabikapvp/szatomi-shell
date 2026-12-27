# What the guidebook could add or change

Everything the shell needed that the guidebook doesn't say. Each one took the closest rule. Tomi decides on each at the end.

| Chapter | What is missing | What the shell does now |
| --- | --- | --- |
| 03 Color | Another accent color for people who don't want red | Live things, today, pointers and the control center button take it. Errors and deleting stay red. Accent text is moved lighter or darker until it has 4.5 to 1 |
| 04 Boxes | Corners in steps | Small is half, large is 1.3 times. A panel around boxes is still counted from the inside out |
| 05 Space | What is on a title bar besides the name and the button | The name in small body text, muted when the window isn't in use, shortened with dots. The close button is a square as high as the bar, with a hover square inside. Dragging the bar moves the window. The 6 px ring goes around bar and window together. The bar grows with scale and text size, and can be switched off |
| 20 The desktop | How large a laptop's own display starts | At 100%, also where Hyprland's auto would take 150%. From 180 pixels per inch on, the scale that comes closest to 150 per inch without half pixels. The settings can change it |
| 05 Space | Programs that draw their own title bar | They keep theirs and don't get a second one |
| 06 Text | Icons beside text at 1.5 times | They grow with the text. Icons alone in a box don't |
| 11 Charts | A dial with large text | The number stops growing at 72% of the ring's width, so it never touches the ticks |
| 12 Motion | Slower and faster | All springs and colors take 1.5 or 0.67 times as long |
| 09 Controls | Tabs with too little room | They scroll sideways, and the chosen one stays in view |
| 09 Controls | Dragging a filled block | It moves with the hand from where the value was. Touching it doesn't jump the value to the pointer |

## 21 Bar: missing or decided while building

- **The menu of the music** isn't described. Made: cover, title, artist, a row of squares for the position, and back, play, next.
- **Keyboard language** isn't on the list of icons. It is a choice on the Bar page, off at first, and says two letters like HU. A click changes to the next one.
- **Bluetooth on the bar** is a choice too, off at first.
- **A bar at the top** mirrors everything: menus open below it, the small piece in fullscreen hangs from the upper edge.
- **A menu that is taller than the screen**, at large sizes, scrolls as a whole. The notifications in the time panel scroll on their own first, so the month stays in view.
- **Menus are wider with larger text**, half as much as the text grows.
- **Several messages in the line** say who they are from when it's one person, otherwise the program: "3 messages from Anna", "3 messages from Mail".
- **A tooltip isn't shown** for an icon whose menu is open, because it would lie on the menu.
- **A device connecting** means Bluetooth, with its sound and the quick pop-up. A USB stick or mouse has neither, the guidebook has no picture for that.
- **At 5% the battery's line goes ahead** of a notification that is there. That one comes back after it.

## 22 Control center and launcher: missing or decided while building

- **A board with 3 or 5 columns** has a stock layout of its own, so nothing is left empty.
- **Cells grow with larger text**, half as much as the text. A 1 × 1 box with a number leaves out the % from 125% on.
- **A box on its way to a taken place** swaps with what is there if both have room, otherwise the others move down. Empty rows close up.
- **A box from the list** takes the first of its sizes that has room where you drop it.
- **The free row and the list** come when you let go of the first box, not while you hold it. The panel would move away under your hand.
- **Rearranging with the keyboard:** "> rearrange boxes" starts it, Tab chooses, arrows move, + and - change the size, Delete takes off.
- **Brightness without a backlight:** the microphone has its place. Without Wi-Fi or Bluetooth something else of the same size is there, like the timer, so the board has no hole.
- **The page behind processor and memory** isn't drawn. Made: the three charts and the six busiest programs.
- **Music in three columns** has no cover, there is no room for the buttons beside it.
- **Order of results:** a name that starts with the words, a word in the name or a keyword of a page, then the rest. Files come after programs, settings and commands.
- **What a computer lacks** isn't in the list either: Wi-Fi, Bluetooth, brightness, battery, graphics.

## 23 Settings: missing or decided while building

- **The page for theme and appearance** is one, called Theme. Size, text size, corners and the accent are on it.
- **A window narrower than 680 px** shows only the icons of the pages. Controls without room beside their name go below it.
- **What the search shows** isn't drawn. Made: the pages by their name, then every setting that fits with its control, so it can be changed right there.
- **A display that is off, or shows the picture of another,** isn't in the plan. It has a row below, with a button to turn it on.
- **Names on the displays** while the page is open are at the lower left, because the upper left of the window is where the pages are.
- **Moving a display** doesn't ask to keep it, nothing can go dark from it. Resolution, refresh rate, size, rotation and turning off do.
- **"Forget these changes"** goes back to the displays of the Hyprland config.
- **More than three new fonts:** three are shown in their own letters, the rest by name.
- **A removed font** is only moved aside, and the notification has Undo.
- **Default apps, apps that start by themselves and storage** aren't drawn. Made from the usual rows. Emptying the trash needs a held button.
- **Your servers** are edited on the control center page. The list is empty at first.
- **A shortcut that is taken** says who has it below its name, and keeps listening.

## 24 Lock and power: missing or decided while building

- **The words of the power menu** are 66 px as the text says. The picture shows them larger.
- **Unsaved files** are guessed from the titles of the windows, no program says it. A running recording is said too.
- **"Restart into BIOS"** is only there when the computer can do it.
- **A password that isn't finished** is forgotten after 30 seconds, and Esc brings the clock back at once.
- **Caps lock** is said in a box above the password.
- **What the computer says about the password,** like how long an account is locked, is shown as it says it.
- **On a narrow or enlarged screen** the box with the music goes to the top, and away while a password is typed.
- **The screensaver stays** over the lock screen until someone comes.
- **A recording or a shared screen** keeps the computer awake, like a video does.
- **The names on the login screen** are only there when more than one person can log in. Another session is chosen by clicking its name.
- **The squares at startup** stand for the wallpaper, the displays and the programs. What is missing is said after 2 seconds, and after 10 the desktop comes anyway.
- **Startup is shown once** after logging in, not when only the shell starts again.

## 25 Tools: missing or decided while building

- **The clipboard opens at the pointer.** On Wayland no program is told where the text cursor of another one is.
- **A pasted thing** is put in the clipboard and Ctrl V is pressed for you. Terminals get Ctrl Shift V.
- **A copied thing stays** when the program it came from is closed.
- **Emoji** start with the ones used last. Skin colors aren't in the list, only the yellow ones. The same tab has the symbols, after the emoji.
- **Screenshot with the keyboard:** 1 to 5 or Tab choose what to take, Ctrl and the arrows change the size of the area.
- **Text and QR code** are only in the bar when the computer has the programs to read them.
- **Drawing has red and black.** The red square changes between them. Hide is a solid box, because blurred text can be read again.
- **The small picture:** to the right it is thrown away, in any other direction it's dragged into a window.
- **While recording or sharing,** notifications are quiet and the bar shows a red square. A click on it stops a recording. A shared screen can only be stopped in the program that shows it.
- **The overview has one empty workspace** at the end, so a window can be dragged to a new one.
- **A window whose picture can't be shown** has its icon in the middle.
- **Who asks for a password** isn't always known. Then the prompt says "A program wants to …".
- **Who wants to see the screen** isn't told to the shell, so it says "A program" there too. More than three choices are in rows of three.

## 26 Small apps: missing or decided while building

- **Playlists are lists of files.** The folders of the old player were read in once as playlists. Taking a song out of one never touches the file, and can be undone.
- **The first playlist is Favorites,** filled with the heart. It can't be renamed or deleted.
- **A row of a song has the artist too,** where there is room.
- **A narrow music window**: the title takes two lines, the cover gets smaller and then goes, and the buttons stay whole.
- **The dots of the music** follow how loud it was in the last moments, so quiet songs move as well.
- **In the timer** a number alone is minutes, and "1:30" is an hour and a half, as in the launcher. Seconds are "45 s".
- **"5 more minutes"** is beside Stop in the time menu, not in the line of the bar, which has room for one action.
- **An alarm rings once** and then switches itself off. It rings only while the computer is on.
- **The autoclicker** has a number field beside its ruler for more than 50 per second, up to 1000.
- **Moving the mouse quickly** means about 600 px in a tenth of a second.
- **Notes** open at the pointer, are plain text, and are named by their first line. An empty one isn't kept.

## 27 Wallpaper, terminal and other apps: missing or decided while building

- **While choosing a wallpaper** it is in front of the windows, otherwise it couldn't be seen changing. Esc brings the last one back.
- **The names in the selector** are Characters, Square dots, Logo and Plain, then your own pictures by their file names.
- **The icon in square dots** can be one of sixteen.
- **How a photo becomes square dots** isn't described. Made: a switch above the pictures. All squares are the same size and gray, they are only closer together where the photo is light on black, or dark on cream. The corner of the lock screen's clock stays empty. A photo with one clear shape works best.
- **Widgets** are only on the main display. They are arranged on a grid over the whole wallpaper and rest while windows cover them.
- **The prompt and the start screen** come after the user's own shell settings and change nothing in them. `SZATOMI_PROMPT=off` and `SZATOMI_WELCOME=off` in them keep their own.
- **The start screen's three facts** are the system, the free space and how long the computer has been on. A small window doesn't show it.
- **KDE's programs** like Dolphin get the colors from two files made out of the values. They change between light and dark when they are opened again.
- **What other apps looked like before** is kept, and comes back when "Other apps follow" is switched off.
- **The first start** leaves out Wi-Fi on a computer that has none, so it has three squares there. It shows six wallpapers, the rest is in the selector.
- **Another lock screen** can be used instead of the shell's own, with the hidden setting `lockCommand`. Then the computer isn't locked before it sleeps.

## 23 Settings, Updates (added with the installer)

- **What is in the list:** the shell first, then the system, then the AUR, which is marked. The first 12 are shown, the rest behind "Show all".
- **What is new in a version of the shell** has a box of its own, from `CHANGELOG.md`. The guidebook only has name, old and new version.
- **One notification for each version of the shell.** Packages have new versions every day, so for them the black square is enough.
- **A failed update:** the shell goes back to the version before and says so. Packages can't be taken back like that, there the page says that it didn't finish and Details has the reason.
- **The password prompt was closed:** nothing more is installed, also not the shell, and no notification.
- **Files of the shell changed by hand** are never overwritten. The update of the shell stops and says why.
- **The installer** has no look in the guidebook. It is plain text in the terminal, red only for what failed.

## 24 Startup, before the login screen: missing or decided while building

- **The row** follows how far the start is, by how long the last ones took. It has no number and no percent.
- **The gray line** comes after 5 seconds without anything new. It says what is waited for: checking the disk, the network, a device, or only "Still starting".
- **The password of a disk** takes the place of the squares. The letters are signs that keep changing, as on the lock screen.
- **Shutting down** shows the logo alone. The guidebook only describes the start.
- **Sizes** go in five steps by the display, and on a laptop by how close the pixels of its own display are.
- **Light mode** has a short black moment before the login screen, while Hyprland takes over the display. In dark mode it can't be seen.
- **Text** is behind Esc. A start that fails leaves the logo by itself, and the fallback entry never has it.

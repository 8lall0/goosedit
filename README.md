# goosedit

<img src="docs/goose.svg" width="96" align="right" alt="">

A text editor written in [Honk](https://github.com/8lall0/honk) and drawn on the
graphics chip with Vulkan, for Linux with X11 and for Windows.
[Its page](https://8lall0.github.io/goosedit/) shows more.

![goosedit with a folder, two tabs and a Honk file](docs/editor.png)

It is young: keep copies of your files. On Windows it has run only under Wine so
far. Like Honk, it is an AI-assisted experiment: much of it was written with an
AI assistant (Claude), directed by a person.

## Build

You need Honk 0.7.2 or newer, clang, a Vulkan driver, and the development files of
Vulkan, xcb, xkbcommon and xkbcommon-x11 (on Debian and Ubuntu: `libvulkan-dev
libxcb1-dev libxkbcommon-dev libxkbcommon-x11-dev`; on Arch: `vulkan-icd-loader
libxcb libxkbcommon-x11`).

    honk build -o goosedit .
    ./goosedit [FOLDER] [FILE]...

## Keys

| Keys | |
| --- | --- |
| Ctrl+S, Ctrl+Shift+S, Ctrl+N | save, save as, new |
| Ctrl+W, Ctrl+Q | close the tab, close goosedit |
| Ctrl+O, Alt+F (E, S, N, V, G, T) | open a file or a folder; the menus |
| Alt+C, Alt+W, Alt+R in Find | upper and lower case differ, whole words, a regular expression |
| Ctrl+P | go to a file by its name, or some of its letters; `name:12` goes to its line 12 |
| Shift+wheel | scroll sideways |
| Ctrl+Tab, Ctrl+Page Up/Down, Ctrl+B | the next tab, the sidebar |
| Ctrl+Z, Ctrl+Y | undo, redo |
| Ctrl+F, then Enter, Shift+Enter (or F3) | find, the next, the one before |
| F12, Alt+Left | go to the definition in a Honk file, and back |
| Ctrl+Shift+F, then F4, Shift+F4 | find in the whole folder, the next, the one before |
| Ctrl+Shift+H | replace in the whole folder; the files stay open to look at, Ctrl+Alt+S saves them |
| Shift+F12, F2 | list the uses of a name, rename it everywhere; the mouse resting on one tells what it is |
| Ctrl+Shift+P | all commands by name |
| Ctrl+\\ | move the tab to the other half of the window |
| Ctrl+Shift+M | show or hide the small picture of the text |
| Ctrl+M | the matching bracket |
| Ctrl+Shift+B, F7, Shift+F7, Ctrl+Shift+F7 | bookmark the line or not; the next, the one before; remove all |
| Alt+Shift+Up, Down; Shift and the right button | a caret more above or under; select a rectangle |
| F5, F6, Shift+F5 | run the program, run the folder's tests, stop; F4 or a click goes to an error |
| right button in the sidebar | new file, new folder, rename, move to the trash |
| Ctrl+H | replace all |
| Ctrl+Shift+I | format Honk, as `honk fmt` |
| Ctrl+G | go to a line by its number |
| Ctrl+/ (also the number pad's) | comment the selected lines, or not any more |
| Tab, Shift+Tab | move the selected lines right, left |
| Tab, or Down and Enter | take one of the names offered while typing Honk |
| Ctrl+Shift+D, Ctrl+J, Ctrl+Shift+K, Ctrl+Shift+Up/Down | double, join, delete, move the line |
| Ctrl+L, Ctrl+Shift+L, F9 | select the line, a caret in each selected line, sort the lines |
| Ctrl+Enter, Ctrl+Shift+Enter | a new line under this one, above it |
| Ctrl+Shift+T, the middle button on a tab | open the closed tab again; close it |
| Ctrl+R, Ctrl+U, Ctrl+Shift+U | go to a declaration, lower and upper case |
| Ctrl++, Ctrl+-, Ctrl+0; Ctrl+, | bigger, smaller, usual text; the settings' box |
| F8, Shift+F8, Ctrl+F8 | fold the block or show it again; fold all, unfold all |
| the small picture, the bar at the right | a click goes there, a drag scrolls |
| Alt+Z | long lines go on in the rows under them |
| Ctrl+Shift+Y | light or dark colors |
| a tab dragged, or the right button on it | another order, or half; close the others, copy its path |
| Ctrl+D, Ctrl+click | select the word, then its next place; one more caret |
| Alt+F3 | select each place with the same text |
| Ctrl+K Ctrl+D; Ctrl+K Ctrl+K, Ctrl+K Ctrl+BackSpace | leave this place for the next; delete to the line's end, to its start |
| Ctrl+A, C, X, V | select all, copy, cut, paste |

## Settings and unsaved work

What is not saved is kept in `~/.local/state/goosedit` a second after you type
it, and is there again after a crash. Started without a file or folder,
goosedit opens what was open last.

The settings are a text, `~/.config/goosedit/settings.toml`: the colors, the text's size, the
font, how many spaces a step to the right is.

The errors in Honk files are underlined while you type, and told at the bottom
for the caret's line. This needs `honk` in PATH, or its path in
GOOSEDIT_HONK.

## How it is made

- `ui/` draws lists, fields and text, and finds what was clicked: the start of a
  UI library for Honk. `check/try.sh` uses the editor with keys and clicks.
- `font/` reads TrueType fonts and draws their glyphs, `text/` holds the file, `edit/`
  changes it (carets, selections, undo),
  `syntax/` colors it, `tree/` lists a folder, `search/` looks through it
  for a `pattern/`, `settings/` reads the settings,
  `run/` runs programs,
  `files/` makes, renames and deletes, `watch/` notices other programs' changes, `problems/` talks to
  `honk lsp`: ordinary Honk.
- `gpu/` (Vulkan), `window/` and `files/` call C: the parts Honk cannot check. `python3 check/layouts.py HEADERS` compares gpu's structs with Vulkan's
  headers; `sh gpu/shaders.sh` compiles the shaders.
- `GOOSEDIT_STATS=1` scrolls by itself and prints times, `GOOSEDIT_CHECK=1` turns
  on Vulkan's validation layer, `GOOSEDIT_FONT` names a font file.

## Windows

`windows/build.sh goosedit.exe` builds it on Linux, with MinGW and `HONK` naming
the compiler (0.7.2 or later, for files of one system). What differs is in
`window/window_windows.hk`, `gpu/gpu_windows.hk` and `files/files_windows.hk`.
Vulkan comes with the graphics driver.
`GOOSEDIT_EXE=/path/goosedit.exe WINEPREFIX=... check/try.sh` tries it in wine.
Settings are in `%APPDATA%\goosedit`, unsaved work in `%LOCALAPPDATA%\goosedit`.

## License

MIT, see [LICENSE](LICENSE).

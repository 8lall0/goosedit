#!/bin/bash
# try.sh: uses ./goosedit with keys and clicks, in a folder of its own and
# without taking the keyboard, and looks at the files it saves. GOOSEDIT_HONK
# is the compiler; GOOSEDIT_SLOW=3 waits longer, on a busy computer. Needs an X display.
# With GOOSEDIT_EXE=/path/goosedit.exe it tries that one, in wine.
cd "$(dirname "$0")/.." || exit 1
if [ $# = 0 ]; then # its parts, at once: try.sh 2 is the second alone
  T=$(mktemp -d "${TMPDIR:-/var/tmp}/goosedit-parts.XXXX"); jobs=()
  for i in 1 2 3 4 5; do bash "$0" $i > "$T/$i" 2>&1 & jobs+=($!); done
  fail=0; for j in "${jobs[@]}"; do wait $j || fail=1; done
  cat "$T"/?; rm -r "$T"; exit $fail
fi
W=$(mktemp -d "${TMPDIR:-/var/tmp}/goosedit-try.XXXX"); P=$W/p; mkdir -p "$P/sub"
export XDG_STATE_HOME=$W/state XDG_DATA_HOME=$W/data XDG_CONFIG_HOME=$W/config GOOSEDIT_CHECK=1
fail=0; Q=
is() { # what, file, text
  local i=0 # (a save waits for the disk: up to 5 s when others use it)
  while [ -f "$2" ] && [ "$(cat "$2")" != "$3" ] && [ $((i++)) -lt 50 ]; do sleep 0.1; done
  if [ "$(cat "$2")" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: $(head -c 300 "$2")"; fail=1; fi
}
start() { ./goosedit "$@" >> "$W/log" 2>&1 & Q=$!; sleep 1.2; }
if [ -n "$GOOSEDIT_EXE" ]; then # the one for Windows, in a copy of the wine folder WINEPREFIX (goosedit's alone)
  cp -r --reflink=auto "$WINEPREFIX" "$W/wine"; export WINEPREFIX=$W/wine WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=,winemenubuilder.exe=d"
  D=$W/wine/drive_c/users/$USER/AppData # (wine keeps XDG_... to itself)
  rm -rf "$D"/*/goosedit; XDG_CONFIG_HOME=$D/Roaming; XDG_STATE_HOME=$D/Local
  x86_64-w64-mingw32-gcc -w -o "$W/winkeys.exe" check/winkeys.c -luser32 || exit 1
  start() { local a=(); for f in "$@"; do a+=("Z:${f//\//\\}"); done; wine "$GOOSEDIT_EXE" "${a[@]}" >> "$W/log" 2>&1 & Q=$!; sleep 3; }
fi
keys() { if [ -n "$GOOSEDIT_EXE" ]; then wine "$W/winkeys.exe" "$@"; else python3 check/keys.py "#$Q" "$@"; fi; }
ends() { keys "$@" wait:0.4; if kill -0 $Q 2>/dev/null; then echo "FAIL $1: still runs"; fail=1; kill $Q; fi; wait $Q 2>/dev/null; }

if [ $1 = 1 ]; then
printf 'one two\nthree\n' > "$P/a.txt"; printf 'bee\n' > "$P/sub/b.txt"
start "$P"
# rows of 24 pixels from 6 on: the folder, sub, a.txt
keys click:60,95 up wait:0.3 click:300,88 up click:300,88 up type:X ctrl+s wait:0.3
is "double click selects a word" "$P/a.txt" $'X two\nthree'
keys click:60,70 up wait:0.2 click:60,95 up wait:0.3 ctrl+End type:c ctrl+s wait:0.3
is "a folder opens in the sidebar, and a file in it" "$P/sub/b.txt" $'bee\nc'
keys click:280,45 up ctrl+End type:tab ctrl+s wait:0.3
is "a click on a tab" "$P/a.txt" $'X two\nthree\ntab'
keys ctrl+f type:three wait:0.1 ctrl+Left type:z BackSpace Escape type:3 ctrl+s wait:0.3
is "find, its field edited, and the match replaced" "$P/a.txt" $'X two\n3\ntab'
keys ctrl+h type:t Return type:TT Return ctrl+s wait:0.3
is "replace all" "$P/a.txt" $'X TTwo\n3\nTTab'
keys ctrl+z ctrl+s wait:0.3
is "undone as one step" "$P/a.txt" $'X two\n3\ntab'
keys ctrl+p type:b wait:0.2 Return ctrl+Home type:B ctrl+s wait:0.3
is "Ctrl+P" "$P/sub/b.txt" $'Bbee\nc'
keys ctrl+p wait:0.2 click:600,75 up wait:0.2 ctrl+End type:p ctrl+s wait:0.3
is "a click in Ctrl+P's list" "$P/a.txt" $'X two\n3\ntabp'
keys ctrl+g type:1 Return End click:290,88 drag:330,112 up ctrl+x ctrl+s wait:0.3
[ "$(wc -l < "$P/a.txt")" = 1 ] && echo "ok   dragging selects" || { echo "FAIL dragging selects: $(cat "$P/a.txt")"; fail=1; }
keys ctrl+shift+f type:bee Return wait:0.5 F4 wait:0.2 type:hive ctrl+s wait:0.3
is "found in the folder" "$P/sub/b.txt" $'Bhive\nc'
keys Escape ctrl+shift+f type:hive Return wait:0.5 click:400,523 up wait:0.2 type:H ctrl+s wait:0.3
is "a click on what was found" "$P/sub/b.txt" $'BH\nc'
mkdir "$W/in"; printf 'cat Cat\nacat\n' > "$W/in/1.txt"; printf 'no\n' > "$W/in/2.txt"; printf 'the cat\n' > "$W/in/3.txt"; cp -r "$W/in" "$P/sub/in"
keys Escape ctrl+shift+H type:cat Return wait:0.5 type:dog Return wait:0.2
is "replaced in the folder, not saved yet" "$P/sub/in/3.txt" 'the cat'
keys ctrl+alt+s wait:0.4
is "and saved" "$P/sub/in/3.txt" 'the dog'
is "all of them" "$P/sub/in/1.txt" $'dog dog\nadog'
rm -r "$P/sub/in"; keys ctrl+w ctrl+w wait:0.3
# the sidebar now: the folder, sub, b.txt, a.txt; the menu's rows are 28 high
keys menu:60,70 wait:0.1 click:80,84 up type:new.txt Return wait:0.3 type:n ctrl+s wait:0.3
is "a new file" "$P/sub/new.txt" n
keys menu:60,120 wait:0.1 click:80,190 up type:old.txt Return wait:0.3 type:o ctrl+s wait:0.3
is "renamed, and its tab with it" "$P/sub/old.txt" no
[ -e "$P/sub/new.txt" ] && { echo "FAIL the old name is left"; fail=1; }
printf 'other' > "$P/sub/old.txt"; sleep 1.3; keys ctrl+End type:s ctrl+s wait:0.3
is "changed by another program" "$P/sub/old.txt" others
keys menu:60,120 wait:0.1 click:80,218 up wait:0.3
is "in the trash" "$W/data/Trash/files/old.txt" others
mkdir "$P/aa"; sleep 1.3; keys menu:60,70 wait:0.1 click:80,112 up type:in Return wait:0.3
[ -d "$P/aa/in" ] && echo "ok   a folder of another program, and a new one in it" || { echo "FAIL a new folder"; fail=1; }
# the menus: Edit's first row is Undo, File's third Save
keys ctrl+p type:b wait:0.2 Return ctrl+End type:menu click:20,15 up move:80,15 wait:0.2 click:80,48 up type:M alt+f Down Down Return wait:0.3
is "menus: with the mouse, and with keys" "$P/sub/b.txt" $'BH\ncM'
keys ctrl+o BackSpace BackSpace BackSpace BackSpace type:a.t wait:0.2 Return ctrl+Home type:O ctrl+s wait:0.3
is "Ctrl+O opens a file" "$P/a.txt" $'OX\ntabp'
keys ctrl+o type:su Return wait:0.1 Return wait:0.2 ctrl+p type:b Return ctrl+Home type:Q ctrl+s wait:0.3
is "and a folder" "$P/sub/b.txt" $'QBH\ncM'
ends ctrl+q

fi
if [ $1 = 2 ]; then
printf 'ab{c\ncd(e)\n}ef\n' > "$P/a.txt"; start "$P/a.txt"
keys ctrl+End Up Home alt+shift+Down type:x Escape ctrl+Home Right Right ctrl+m type:y ctrl+s wait:0.3
is "carets one under the other, and the matching bracket" "$P/a.txt" $'ab{c\ncd(e)\nxy}ef\nx'
keys ctrl+a type:one Return type:two Return type:three ctrl+shift+Up ctrl+shift+d ctrl+Home ctrl+shift+u Down ctrl+shift+k ctrl+j ctrl+s wait:0.3
is "whole lines: moved, doubled, deleted, joined; upper case" "$P/a.txt" $'ONE\nthree two'
printf 'func one() {\n}\n\nfunc two() {\n}\n' > "$P/s.go"; sleep 1.3
keys ctrl+o type:s.go Return wait:0.2 ctrl+r type:two wait:0.1 Return End type:Z ctrl+s ctrl+w wait:0.3
is "Ctrl+R" "$P/s.go" $'func one() {\n}\n\nfunc two() {Z\n}'
printf 'cat Cat category\ncat\n' > "$P/f.txt"; sleep 1.3
keys ctrl+o type:f.t Return wait:0.2 ctrl+f type:cat wait:0.1 Return alt+c alt+w Return wait:0.1 Escape type:dog ctrl+h type:cat Return type:x Return ctrl+s wait:0.3
is "find: case, whole words" "$P/f.txt" $'dog Cat category\nx'
keys ctrl+h alt+c alt+w alt+r type:c.t Return type:o Return ctrl+s wait:0.2 ctrl+w wait:0.2
is "a regular expression replaced" "$P/f.txt" $'dog o oegory\nx'
printf 'a\n\tb\n' > "$P/m.go"; sleep 1.3
keys ctrl+o type:m.go Return wait:0.2 ctrl+plus ctrl+plus ctrl+End type:'f(x){' Return type:'"y' ctrl+s wait:0.2 ctrl+0 ctrl+w wait:0.2
is "brackets in twos, and the file's tabs" "$P/m.go" $'a\n\tb\nf(x){\n\t"y"\n}'
keys ctrl+comma Up Up Return wait:0.2 ctrl+End type:'indent = 2' ctrl+s wait:0.2
grep -c "^indent" "$XDG_CONFIG_HOME/goosedit/settings.toml" > "$W/count"
is "wrong settings are told, not used" "$W/count" 2
keys ctrl+z ctrl+s wait:0.1 ctrl+plus wait:1.5 ctrl+w wait:0.2
grep '^size' "$XDG_CONFIG_HOME/goosedit/settings.toml" > "$W/size"; is "Ctrl++ is kept in the settings" "$W/size" "size = 16.0"
keys ctrl+shift+p type:selectall wait:0.1 Return type:k ctrl+shift+p type:saveall wait:0.1 Return wait:0.3
is "commands by name" "$P/a.txt" k
ends ctrl+q

fi
if [ $1 = 3 ]; then
printf 'left\n' > "$P/a.txt"; printf 'right\n' > "$P/b.txt"; start "$P/a.txt" "$P/b.txt"
keys ctrl+backslash wait:0.1 type:1 click:100,90 up type:2 click:700,90 up type:3 ctrl+alt+s wait:0.3
is "the left half" "$P/a.txt" $'left2'
is "the right half" "$P/b.txt" $'1right3'
keys ctrl+w type:4 ctrl+s wait:0.3
is "closing the right one leaves the left" "$P/a.txt" $'left24'
ends ctrl+q

printf 'a\n' > "$P/a.txt"; printf 'b\n' > "$P/b.txt"; start "$P/a.txt" "$P/b.txt"
keys click:30,48 drag:60,48 drag:140,48 up wait:0.2 menu:30,48 wait:0.2 move:60,108 click:60,108 up wait:0.2 type:X ctrl+Tab type:Y ctrl+s wait:0.3
is "a tab dragged, and the ones after it closed" "$P/b.txt" $'XYb'
printf 'a\n' > "$P/a.txt"; keys ctrl+shift+t wait:0.2 type:Q ctrl+s wait:0.2
is "the closed tab again" "$P/a.txt" "Qa"
keys middle:30,48 wait:0.2 ctrl+End type:c Return type:b Up ctrl+l ctrl+l F9 ctrl+Home ctrl+Return type:i ctrl+s wait:0.3
is "the middle button closes a tab; lines sorted, and a new one" "$P/a.txt" $'Qa\ni\nb\nc'
keys ctrl+comma Down Down Down Return Escape wait:0.3
grep -q '^picture = false' "$XDG_CONFIG_HOME/goosedit/settings.toml" && echo "ok   the settings' box" || { echo "FAIL the settings' box"; fail=1; }
keys ctrl+comma wait:0.3 click:800,271 up click:640,157 drag:700,157 drag:760,157 up wait:0.4 Escape ctrl+0 wait:0.1 alt+z ctrl+comma wait:0.3 click:640,157 drag:760,157 up wait:0.4
grep -q '^size = 3[0-9]' "$XDG_CONFIG_HOME/goosedit/settings.toml" && grep -q '^wrap = false' "$XDG_CONFIG_HOME/goosedit/settings.toml" && echo "ok   a slider and a switch" || { echo "FAIL a slider: $(cat "$XDG_CONFIG_HOME/goosedit/settings.toml")"; fail=1; }
keys Escape ctrl+0 ctrl+shift+m ctrl+shift+y wait:0.4
grep -q '^theme = "light"' "$XDG_CONFIG_HOME/goosedit/settings.toml" && echo "ok   light colors" || { echo "FAIL light colors"; fail=1; }
keys ctrl+shift+y wait:0.2
keys ctrl+a type:'in up in' Escape Return type:'long line' ctrl+k ctrl+BackSpace ctrl+Home ctrl+d ctrl+k ctrl+d type:X ctrl+s wait:0.3
is "Ctrl+K and a second key" "$P/a.txt" 'in up X'
keys ctrl+a type:'in up in' Escape alt+F3 type:Y ctrl+s wait:0.3
is "all the same" "$P/a.txt" "Y up Y"
ends ctrl+q

python3 -c 'for i in range(400): print("f%d {\n    x\n}" % i)' > "$P/long.txt"; start "$P/long.txt"
keys click:1040,166 up wait:0.4 type:P ctrl+s wait:0.3
[ "$(grep -n P "$P/long.txt" | cut -d: -f1)" = 51 ] && echo "ok   a click on the small picture goes there" || { echo "FAIL the small picture: $(grep -n P "$P/long.txt")"; fail=1; }
keys ctrl+z ctrl+Home F8 Down type:D shift+F8 Down type:E ctrl+F8 Down type:F ctrl+s wait:0.3
is "folded lines are stepped over" <(head -5 "$P/long.txt") $'f0 {\n    x\nD}\nfE1 {\n  F  x'
ends ctrl+q

python3 -c 'print("word " * 60)' > "$P/wide.txt"; start "$P/wide.txt"
keys alt+z ctrl+Home Down type:X alt+z ctrl+s wait:0.3
grep -qE '^(word ){10,30}X(word )+$' "$P/wide.txt" && echo "ok   a long line wrapped, and its second row" || { echo "FAIL wrapped: $(cat "$P/wide.txt")"; fail=1; }
ends ctrl+q

fi
if [ $1 = 4 ]; then
printf 'l' > "$P/l.txt"; printf 'm' > "$P/m.txt"; printf 'r' > "$P/r.txt"; start "$P" "$P/l.txt" "$P/m.txt" "$P/r.txt"
keys ctrl+backslash wait:0.3
ends ctrl+q
grep -q 'l.txt","at":0,"half":0.*m.txt","at":0,"half":0.*r.txt","at":0,"half":1' "$XDG_STATE_HOME/goosedit/session" && echo "ok   the halves are kept" || { echo "FAIL the halves are kept: $(cat "$XDG_STATE_HOME/goosedit/session")"; fail=1; }
start
keys ctrl+backslash wait:0.2 ctrl+q; wait $Q 2>/dev/null
grep -q 'r.txt","at":0,"half":0' "$XDG_STATE_HOME/goosedit/session" && echo "ok   and are there again" || { echo "FAIL the halves again: $(cat "$XDG_STATE_HOME/goosedit/session")"; fail=1; }
printf 'a\nb\nc\nd\ne\n' > "$P/marks.txt"; start "$P" "$P/marks.txt"
keys ctrl+g type:2 Return ctrl+shift+B ctrl+g type:4 Return ctrl+shift+B ctrl+Home type:0 Return F7 type:B F7 type:D F7 type:- shift+F7 type:+ ctrl+s wait:0.3
is "marks, gone to and around" "$P/marks.txt" $'0\na\n-Bb\nc\n+Dd\ne'
ends ctrl+q
start
keys F7 F7 type:x F7 type:y ctrl+s wait:0.3
is "and there again" "$P/marks.txt" $'0\na\ny-Bb\nc\nx+Dd\ne'
keys ctrl+shift+F7 F7 type:z ctrl+s wait:0.3
is "until they are taken away" "$P/marks.txt" $'0\na\nyz-Bb\nc\nx+Dd\ne'
ends ctrl+q

printf 'sun\n' > "$P/a.txt"; start "$P/a.txt"
keys type:kept wait:1.4; kill -9 $Q; wait $Q 2>/dev/null
is "not saved yet" "$P/a.txt" sun
start; keys ctrl+s wait:0.4; is "unsaved work comes back" "$P/a.txt" keptsun; ends ctrl+q

fi
if [ $1 = 5 ] && [ -n "$GOOSEDIT_HONK" ]; then
  printf 'module p\n' > "$P/honk.mod"; printf 'module main\n\nimport "fmt"\n\nfunc main() {\n    \n}\n' > "$P/main.hk"
  start "$P/main.hk"; sleep 1
  keys ctrl+g type:6 Return End type:fmt.Printl wait:1.5 Tab ctrl+s wait:0.3
  is "a name offered and taken" "$P/main.hk" $'module main\n\nimport "fmt"\n\nfunc main() {\n    fmt.Println\n}'
  printf 'module lib\n\nfunc Two() i64 {\n    return 2\n}\n' > "$P/sub/lib.hk"
  printf 'module main\n\nimport "fmt"\nimport "sub"\n\nfunc main() {\n    let xs []i64\n    fmt.Println("é", xs[sub.Two()])\n}\n' > "$P/main.hk"
  sed -i 's/module lib/module sub/' "$P/sub/lib.hk"
  sleep 1.3; keys F5 wait:${GOOSEDIT_RUN:-3} F4 wait:0.1 type:Z ctrl+s wait:0.3
  is "F5, and F4 goes to where it panicked" "$P/main.hk" $'module main\n\nimport "fmt"\nimport "sub"\n\nfunc main() {\n    let xs []i64\n    fmt.Println("é", xsZ[sub.Two()])\n}'
  keys ctrl+g type:8 Return End Left Left Left Left Left wait:0.2 F2 wait:0.1 type:Deux Return wait:1 F5 wait:1
  is "F2 renames in one file" "$P/main.hk" $'module main\n\nimport "fmt"\nimport "sub"\n\nfunc main() {\n    let xs []i64\n    fmt.Println("é", xsZ[sub.Deux()])\n}'
  is "and in the other" "$P/sub/lib.hk" $'module sub\n\nfunc Deux() i64 {\n    return 2\n}'
  ends ctrl+q
fi
grep -v '^$' "$W/log" && fail=1
[ $fail = 0 ] && rm -r "$W" || echo "see $W"
exit $fail

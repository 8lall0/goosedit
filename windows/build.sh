#!/bin/bash
# build.sh OUT.exe: builds goosedit for Windows, on Linux with MinGW. HONK is
# the compiler.
set -e
cd "$(dirname "$0")/.."
OUT=$(realpath "$1"); W=$(mktemp -d "${TMPDIR:-/var/tmp}/goosedit-win.XXXX"); trap 'rm -r "$W"' EXIT
"${HONK:-honk}" mod download
U=$(echo "${HONK_MODCACHE:-$HOME/.cache/honk/mod}"/github.com/8lall0/ui@"$(sed -n 's|^require github.com/8lall0/ui \([^ ]*\).*|\1|p' honk.mod)")
# vulkan-1.dll comes with the graphics driver; to link, its names are enough
{ echo 'LIBRARY vulkan-1.dll'; echo EXPORTS; cat "$U"/gpu/*.hk | grep -oP '^func \Kvk\w+'; } > "$W/vulkan.def"
x86_64-w64-mingw32-dlltool -d "$W/vulkan.def" -l "$W/libvulkan-1.a"
printf '#!/bin/sh\nexec %s "$@" -L"%s"\n' "${HONK_CC:-clang}" "$W" > "$W/cc"; chmod +x "$W/cc"
HONK_CC=$W/cc HONK_OS=windows "${HONK:-honk}" build -o "$OUT" .
# a program with windows, not one for the console (the PE header's Subsystem)
python3 - "$OUT" <<'P'
import struct, sys
f = open(sys.argv[1], 'r+b'); f.seek(0x3c); pe = struct.unpack('<I', f.read(4))[0]
f.seek(pe + 0x5c); assert f.read(2) in (b'\3\0', b'\2\0'); f.seek(pe + 0x5c); f.write(b'\2\0')
P

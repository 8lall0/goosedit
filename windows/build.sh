#!/bin/bash
# build.sh OUT.exe: builds goosedit for Windows, on Linux with MinGW. The files
# here take the place of those with their names. HONK is the compiler.
set -e
cd "$(dirname "$0")/.."
OUT=$(realpath "$1"); W=$(mktemp -d "${TMPDIR:-/var/tmp}/goosedit-win.XXXX"); trap 'rm -r "$W"' EXIT
git ls-files -co --exclude-standard | grep -E '\.(hk|b64)$' | grep -v '^windows/' | cpio -pdm --quiet "$W"
(cd windows && find . -name '*.hk' -o -name honk.mod | cpio -pdmu --quiet "$W")
cd "$W"
# vulkan-1.dll comes with the graphics driver; to link, its names are enough
{ echo 'LIBRARY vulkan-1.dll'; echo EXPORTS; cat gpu/*.hk | grep -oP '^func \Kvk\w+'; } > vulkan.def
x86_64-w64-mingw32-dlltool -d vulkan.def -l libvulkan-1.a
printf '#!/bin/sh\nexec %s "$@" -L"%s"\n' "${HONK_CC:-clang}" "$W" > cc; chmod +x cc
HONK_CC=$W/cc HONK_OS=windows "${HONK:-honk}" build -o "$OUT" .
# a program with windows, not one for the console (the PE header's Subsystem)
python3 - "$OUT" <<'P'
import struct, sys
f = open(sys.argv[1], 'r+b'); f.seek(0x3c); pe = struct.unpack('<I', f.read(4))[0]
f.seek(pe + 0x5c); assert f.read(2) in (b'\3\0', b'\2\0'); f.seek(pe + 0x5c); f.write(b'\2\0')
P

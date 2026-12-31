#!/bin/sh
# shaders.sh: compiles the shaders (glslc, from shaderc). As base64, since
# embed.File takes text only.
cd "$(dirname "$0")" || exit 1
for s in quad.vert quad.frag; do glslc -O "$s" -o - | base64 -w0 > "$s.b64" || exit 1; done

#version 450
layout(push_constant) uniform Screen { vec2 size; } screen;
layout(location = 0) in vec4 box;    // x, y, width, height in pixels
layout(location = 1) in vec2 atlas;  // the glyph's corner, x < 0: a plain box
layout(location = 2) in vec4 color;
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec2 outAtlas;
void main() {
    vec2 corner = vec2(gl_VertexIndex & 1, gl_VertexIndex >> 1);
    vec2 at = box.xy + corner * box.zw;
    gl_Position = vec4(at / screen.size * 2.0 - 1.0, 0.0, 1.0);
    outColor = color;
    outAtlas = atlas.x < 0.0 ? vec2(-1.0) : atlas + corner * box.zw;
}

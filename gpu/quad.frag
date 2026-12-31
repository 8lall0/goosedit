#version 450
layout(set = 0, binding = 0) uniform sampler2D glyphs;
layout(location = 0) in vec4 color;
layout(location = 1) in vec2 atlas;
layout(location = 0) out vec4 pixel;
void main() {
    if (atlas.x >= 4096.0) {
        // in color: four tiles side by side, color.r wide
        ivec2 at = ivec2(atlas) - ivec2(4096, 0);
        ivec2 next = ivec2(int(color.r * 255.0 + 0.5), 0);
        pixel = vec4(texelFetch(glyphs, at, 0).r, texelFetch(glyphs, at + next, 0).r, texelFetch(glyphs, at + 2 * next, 0).r, texelFetch(glyphs, at + 3 * next, 0).r);
        return;
    }
    float cover = atlas.x < 0.0 ? 1.0 : texelFetch(glyphs, ivec2(atlas), 0).r;
    pixel = vec4(color.rgb, color.a * cover);
}

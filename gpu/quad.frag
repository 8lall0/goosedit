#version 450
layout(set = 0, binding = 0) uniform sampler2D glyphs;
layout(location = 0) in vec4 color;
layout(location = 1) in vec2 atlas;
layout(location = 0) out vec4 pixel;
void main() {
    float cover = atlas.x < 0.0 ? 1.0 : texelFetch(glyphs, ivec2(atlas), 0).r;
    pixel = vec4(color.rgb, color.a * cover);
}

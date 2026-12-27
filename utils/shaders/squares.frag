#version 440
// Shows its source in whole squares, spreading from one point: 72% distance, 28% luck. The luck is the same every time

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float leaving;
    float cell;
    vec2 size;
    vec2 from;
};
layout(binding = 1) uniform sampler2D source;

int luckOf(ivec2 at) {
    uint mixed = uint(at.x * 374761393) ^ uint(at.y * 668265263);
    return int((mixed * 1274126177u >> 8) % 1000u);
}

void main() {
    vec2 place = qt_TexCoord0 * size;
    ivec2 at = ivec2(floor(place / cell));
    float far = max(max(length(from), length(vec2(size.x - from.x, from.y))), max(length(vec2(from.x, size.y - from.y)), length(size - from)));
    float when = length((vec2(at) + 0.5) * cell - from) / far * 0.72 + float(luckOf(at)) / 1000.0 * 0.28;
    bool there = when < progress;
    if (leaving > 0.5) there = !there;
    fragColor = there ? texture(source, qt_TexCoord0) * qt_Opacity : vec4(0.0);
}

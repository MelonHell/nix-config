#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 shelfSize;
    float cornerScale;
} ubuf;
layout(binding = 1) uniform sampler2D cornerMask;

void main() {
    vec2 edge = min(qt_TexCoord0, 1.0 - qt_TexCoord0) * ubuf.shelfSize;
    vec2 uv = min(edge / (32.0 * ubuf.cornerScale), vec2(0.99));
    vec4 mask = texture(cornerMask, uv);
    // Figma 0:38: #282828 at 40%, plus #1A1A1A using Linear Dodge.
    // Adding to premultiplied RGB preserves the transmission of the backdrop.
    float alpha = 0.40 * mask.a;
    float color = (40.0 * alpha + 26.0 * mask.r) / 255.0;
    fragColor = vec4(vec3(color), alpha) * ubuf.qt_Opacity;
}

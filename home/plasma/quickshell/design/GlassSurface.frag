#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 surfaceSize;
    float cornerScale;
    vec4 tint;
    vec4 stroke;
} ubuf;
layout(binding = 1) uniform sampler2D cornerMask;

void main() {
    vec2 edge = min(qt_TexCoord0, 1.0 - qt_TexCoord0) * ubuf.surfaceSize;
    vec2 uv = min(edge / (32.0 * ubuf.cornerScale), vec2(0.99));
    vec4 mask = texture(cornerMask, uv);
    // Qt passes premultiplied colors. The inside stroke uses Figma's Linear Dodge.
    fragColor = (ubuf.tint * mask.a + vec4(ubuf.stroke.rgb * mask.r, 0.0)) * ubuf.qt_Opacity;
}

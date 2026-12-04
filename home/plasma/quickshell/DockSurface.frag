#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 shelfSize;
    float cornerExtent;
    float exponent;
} ubuf;

// Signed distance to a rectangle with continuous superelliptic corners.
// The gradient correction keeps the keyline equally thin along the diagonal.
float contour(vec2 point) {
    float r = ubuf.cornerExtent;
    vec2 q = abs(point) - ubuf.shelfSize * 0.5 + r;
    if (min(q.x, q.y) <= 0.0)
        return max(q.x, q.y) - r;
    float exponent = ubuf.exponent;
    vec2 u = q / r;
    float norm = pow(dot(pow(u, vec2(exponent)), vec2(1.0)), 1.0 / exponent);
    float gradient = length(pow(u / norm, vec2(exponent - 1.0)));
    return r * (norm - 1.0) / gradient;
}

void main() {
    // The item includes a one-point transparent margin for the exterior hairline.
    vec2 p = (qt_TexCoord0 - 0.5) * (ubuf.shelfSize + 2.0);
    float d = contour(p);
    float pixel = max(length(vec2(dFdx(d), dFdy(d))), 0.001);
    float outside = clamp(0.5 + (0.5 - d) / pixel, 0.0, 1.0);
    float surface = clamp(0.5 - d / pixel, 0.0, 1.0);
    float inside = clamp(0.5 - (d + 1.0) / pixel, 0.0, 1.0);

    // Premultiplied colors. The white keyline is composited over the material
    // so its brightness follows the wallpaper and any windows under the dock.
    const vec4 material = vec4(vec3(0.214) * 0.54, 0.54);
    vec4 rim = 0.15 * vec4(1.0) + 0.85 * material;
    fragColor = ubuf.qt_Opacity * (vec4(0.0, 0.0, 0.0, 0.48) * (outside - surface)
        + rim * (surface - inside) + material * inside);
}

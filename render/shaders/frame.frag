#version 440
// A cropped picture inside a rounded rectangle, antialiased at any output size
// and under perspective. seam cuts the picture along a slanted line.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 size;
    vec4 crop;
    vec4 stroke;
    float strokeWidth;
    float feather;
    vec4 seam; // xy: a point on the line, zw: its normal; keeps the positive side
};
layout(binding = 1) uniform sampler2D source;

float box(vec2 p, vec2 half_, float r) {
    vec2 q = abs(p) - half_ + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    float d = box(p - size * 0.5, size * 0.5, radius);
    float w = max(fwidth(d), 1e-4) * feather;
    vec4 c = texture(source, crop.xy + qt_TexCoord0 * crop.zw);
    if (strokeWidth > 0.0) {
        float t = clamp((d + strokeWidth) / w + 0.5, 0.0, 1.0) * stroke.a;
        c = vec4(mix(c.rgb, stroke.rgb, t), max(c.a, t));
    }
    float a = clamp(0.5 - d / w, 0.0, 1.0);
    if (dot(seam.zw, seam.zw) > 0.0) {
        float s = dot(p - seam.xy, seam.zw);
        a *= clamp(0.5 + s / max(fwidth(s), 1e-4), 0.0, 1.0);
    }
    fragColor = c * a * qt_Opacity;
}

//!HOOK OUTPUT
//!BIND HOOKED
//!DESC ASCII: fine marks with Scharr contours

// Home Manager enables color for the 3x3 variant on Ctrl+8.
#define ASCII_COLOR 0
const vec3 weights = vec3(0.2126, 0.7152, 0.0722);

// Native 3x3 marks, read left to right from the least significant bit.
// Space, dot, colon, dash, diamond, plus, cross, bars, hash, solid.
float mark(int glyph, int bit) {
    const int masks[10] = int[10](
        0x000, 0x010, 0x082, 0x038, 0x0aa,
        0x0ba, 0x155, 0x16d, 0x1ef, 0x1ff
    );
    return float((masks[glyph] >> bit) & 1);
}

float luma(vec2 offset) {
    return dot(HOOKED_tex(HOOKED_pos + offset * HOOKED_pt).rgb, weights);
}

vec4 hook() {
    vec2 p = mod(floor(HOOKED_pos * HOOKED_size), 3.0);
    int bit = int(p.x + 3.0 * p.y);
    float tl = luma(vec2(-1, -1)), t = luma(vec2(0, -1)), tr = luma(vec2(1, -1));
    vec3 pixel = HOOKED_tex(HOOKED_pos).rgb;
    float l  = luma(vec2(-1,  0)), y = dot(pixel, weights), r = luma(vec2(1, 0));
    float bl = luma(vec2(-1,  1)), b = luma(vec2(0,  1)), br = luma(vec2(1,  1));

    // Sample the same center for every pixel of a mark.
    vec3 center = HOOKED_tex(HOOKED_pos + (vec2(1.0) - p) * HOOKED_pt).rgb;
    float tone = clamp(dot(center, weights), 0.0, 1.0);
    int glyph = int(min(9.0, tone * 13.0));

    // Full-resolution Scharr gradient. Its normal selects the tangent stroke.
    vec2 g = (10.0 * vec2(r - l, b - t)
            + 3.0 * vec2(tr + br - tl - bl, bl + br - tl - tr)) / 16.0;
    float strength = length(g);
    int stroke = g.x * g.y > 0.0 ? 0x054 : 0x111; // / or backslash
    if (abs(g.x) > 2.414 * abs(g.y)) stroke = 0x092; // |
    if (abs(g.y) > 2.414 * abs(g.x)) stroke = 0x038; // -
    float line = float((stroke >> bit) & 1);

    // Keep fine dark lines even where opposite gradients cancel at their center.
    float detail = y - 0.25 * (l + r + t + b);
    float edge = smoothstep(0.035, 0.19, max(strength, 2.0 * abs(detail)));
#if !ASCII_COLOR
    center = vec3(tone);
    pixel = vec3(y);
#endif
    vec3 fill = mark(glyph, bit) * center;
    vec3 contour = clamp(pixel + 0.65 * detail, 0.0, 1.0);
    return vec4(mix(fill, contour * (0.72 + 0.28 * line), edge), 1.0);
}

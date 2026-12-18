//!HOOK OUTPUT
//!BIND HOOKED
//!DESC ASCII: 2x2 microtype with full-resolution color

const vec3 weights = vec3(0.2126, 0.7152, 0.0722);

float luma(vec2 offset) {
    return dot(HOOKED_tex(HOOKED_pos + offset * HOOKED_pt).rgb, weights);
}

vec4 hook() {
    vec3 pixel = HOOKED_tex(HOOKED_pos).rgb;
    float y = dot(pixel, weights);
    vec2 pos = floor(HOOKED_pos * HOOKED_size);
    vec2 p = mod(pos, 2.0);
    int bit = int(p.x + 2.0 * p.y);

    // Share only the coverage pattern. Keep each pixel's original color.
    float tone = luma(vec2(0.5) - p);
    const float rank[4] = float[4](0.0, 2.0, 3.0, 1.0);
    // Vary the diagonal per cell so flat areas don't form a panel-wide checkerboard.
    vec2 cell = floor(pos * 0.5);
    float phase = fract(52.9829189 * fract(dot(cell, vec2(0.06711056, 0.00583715))));
    int flip = int(phase * 4.0);
    float ink = clamp(tone * 5.2 - rank[bit ^ flip], 0.0, 1.0);
    vec3 fill = pixel * mix(0.62, 1.0, ink);

    float tl = luma(vec2(-1, -1)), t = luma(vec2(0, -1)), tr = luma(vec2(1, -1));
    float l  = luma(vec2(-1,  0)), r = luma(vec2(1, 0));
    float bl = luma(vec2(-1,  1)), b = luma(vec2(0,  1)), br = luma(vec2(1,  1));
    vec2 g = (10.0 * vec2(r - l, b - t)
            + 3.0 * vec2(tr + br - tl - bl, bl + br - tl - tr)) / 16.0;
    float detail = y - 0.25 * (l + r + t + b);
    float edge = smoothstep(0.025, 0.15, max(length(g), 2.0 * abs(detail)));
    int stroke = g.x * g.y > 0.0 ? 6 : 9;
    if (abs(g.x) > 2.414 * abs(g.y)) stroke = 5;
    if (abs(g.y) > 2.414 * abs(g.x)) stroke = 3;
    float line = float((stroke >> bit) & 1);
    vec3 contour = clamp(pixel + 0.5 * detail, 0.0, 1.0);
    return vec4(mix(fill, contour * (0.88 + 0.12 * line), edge), 1.0);
}

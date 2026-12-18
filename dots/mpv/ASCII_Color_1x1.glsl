//!HOOK OUTPUT
//!BIND HOOKED
//!DESC ASCII: ultra-ultra fine color (1x1)

const vec3 weights = vec3(0.2126, 0.7152, 0.0722);

float luma(vec2 offset) {
    return dot(HOOKED_tex(HOOKED_pos + offset * HOOKED_pt).rgb, weights);
}

vec4 hook() {
    vec3 pixel = HOOKED_tex(HOOKED_pos).rgb;
    float y = dot(pixel, weights);
    // One ink decision per output pixel. Screen-locked to avoid animated grain.
    vec2 p = floor(HOOKED_pos * HOOKED_size);
    float rank = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
    // Limit contrast between adjacent pixels and soften changes around the threshold.
    float ink = smoothstep(-0.35, 0.35, 1.3 * y - rank);
    vec3 fill = pixel * mix(0.68, 1.0, ink);

    float tl = luma(vec2(-1, -1)), t = luma(vec2(0, -1)), tr = luma(vec2(1, -1));
    float l  = luma(vec2(-1,  0)), r = luma(vec2(1, 0));
    float bl = luma(vec2(-1,  1)), b = luma(vec2(0,  1)), br = luma(vec2(1,  1));
    vec2 g = (10.0 * vec2(r - l, b - t)
            + 3.0 * vec2(tr + br - tl - bl, bl + br - tl - tr)) / 16.0;
    float detail = y - 0.25 * (l + r + t + b);
    float edge = smoothstep(0.025, 0.15, max(length(g), 2.0 * abs(detail)));
    vec3 contour = clamp(pixel + 0.5 * detail, 0.0, 1.0);
    return vec4(mix(fill, contour, edge), 1.0);
}

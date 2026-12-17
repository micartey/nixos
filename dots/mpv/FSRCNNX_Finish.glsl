//!HOOK LUMA
//!BIND HOOKED
//!WHEN OUTPUT.w LUMA.w > OUTPUT.h LUMA.h > *
//!WIDTH OUTPUT.w
//!HEIGHT OUTPUT.h
//!DESC FSRCNNX: finish fractional scale with anti-ringing Catmull-Rom

// 360p -> 720p -> 1440p via the networks, then 1.5x for a 2160p target.
vec4 cubicWeights(float t) {
    float t2 = t * t;
    float t3 = t2 * t;
    return 0.5 * vec4(-t + 2.0*t2 - t3,
                       2.0 - 5.0*t2 + 3.0*t3,
                       t + 4.0*t2 - 3.0*t3,
                       t3 - t2);
}

vec4 hook() {
    vec2 phase = fract(HOOKED_pos * HOOKED_size - 0.5);
    vec2 base = HOOKED_pos - phase * HOOKED_pt;
    vec4 wx = cubicWeights(phase.x);
    vec4 wy = cubicWeights(phase.y);
    float value = 0.0;
    vec2 bounds = vec2(1e6, -1e6);
    for (int y = 0; y < 4; ++y) {
        vec4 row;
        for (int x = 0; x < 4; ++x) {
            row[x] = HOOKED_tex(base + vec2(x - 1, y - 1) * HOOKED_pt).r;
        }
        value += dot(row, wx) * wy[y];
        // Limit overshoot to the four samples surrounding the output pixel.
        if (y == 1 || y == 2) {
            bounds.x = min(bounds.x, min(row.y, row.z));
            bounds.y = max(bounds.y, max(row.y, row.z));
        }
    }
    return vec4(clamp(value, bounds.x, bounds.y), 0.0, 0.0, 1.0);
}

//!HOOK OUTPUT
//!BIND HOOKED
//!SAVE MICROTYPE
//!COMPONENTS 2
//!DESC Connected 2x2: Ultra ink and source luminance

vec4 hook() {
    const vec3 weights = vec3(0.2126, 0.7152, 0.0722);
    vec2 p = mod(floor(HOOKED_pos * HOOKED_size), 2.0);
    int bit = int(p.x + 2.0 * p.y);
    float tone = dot(HOOKED_tex(HOOKED_pos + (vec2(0.5) - p) * HOOKED_pt).rgb, weights);
    const float rank[4] = float[4](0.0, 2.0, 3.0, 1.0);
    float ink = clamp(tone * 5.2 - rank[bit], 0.0, 1.0);
    return vec4(ink, dot(HOOKED_tex(HOOKED_pos).rgb, weights), 0.0, 1.0);
}

//!HOOK OUTPUT
//!BIND HOOKED
//!BIND MICROTYPE
//!DESC Connected 2x2: link marks along contours

// Require ink on both sides. Reject links across a brightness boundary.
float bridge(vec2 a, vec2 b, float y) {
    float jump = max(abs(a.y - y), abs(b.y - y));
    return min(a.x, b.x) * (1.0 - smoothstep(0.035, 0.14, jump));
}

vec4 hook() {
    vec3 pixel = HOOKED_tex(HOOKED_pos).rgb;
    vec2 c = MICROTYPE_tex(MICROTYPE_pos).rg;
    vec2 tl = MICROTYPE_texOff(vec2(-1, -1)).rg;
    vec2 t  = MICROTYPE_texOff(vec2( 0, -1)).rg;
    vec2 tr = MICROTYPE_texOff(vec2( 1, -1)).rg;
    vec2 l  = MICROTYPE_texOff(vec2(-1,  0)).rg;
    vec2 r  = MICROTYPE_texOff(vec2( 1,  0)).rg;
    vec2 bl = MICROTYPE_texOff(vec2(-1,  1)).rg;
    vec2 b  = MICROTYPE_texOff(vec2( 0,  1)).rg;
    vec2 br = MICROTYPE_texOff(vec2( 1,  1)).rg;
    float y = c.y;
    vec2 g = (10.0 * vec2(r.y - l.y, b.y - t.y)
            + 3.0 * vec2(tr.y + br.y - tl.y - bl.y, bl.y + br.y - tl.y - tr.y)) / 16.0;
    // Project the edge tangent onto horizontal, vertical and both diagonals.
    // In flat regions, keep a light horizontal link instead of closing every gap.
    vec2 tangent = vec2(-g.y, g.x) / max(length(g), 0.0001);
    vec4 alignment = vec4(tangent, 0.707107 * vec2(tangent.x + tangent.y, tangent.x - tangent.y));
    vec4 direction = mix(vec4(0.48, 0.0, 0.0, 0.0),
                         smoothstep(vec4(0.70), vec4(1.0), abs(alignment)),
                         smoothstep(0.012, 0.10, length(g)));
    vec4 links = direction * vec4(bridge(l, r, y), bridge(t, b, y),
                                  bridge(tl, br, y), bridge(tr, bl, y));
    float join = max(max(links.x, links.y), max(links.z, links.w));
    float ink = max(c.x, join);

    float detail = y - 0.25 * (l.y + r.y + t.y + b.y);
    float edge = smoothstep(0.025, 0.18, max(length(g), 2.0 * abs(detail)));

    // Sharpen the source before applying ink, so glyph gaps don't create halos.
    float lo = min(min(l.y, r.y), min(t.y, b.y));
    float hi = max(max(l.y, r.y), max(t.y, b.y));
    float limit = min(0.055, 0.22 * (hi - lo));
    float boost = clamp(0.9 * detail, -limit, limit) * edge;
    vec3 sharp = clamp(pixel + boost, 0.0, 1.0);
    float coverage = mix(0.20, 1.0, ink);
    return vec4(sharp * mix(coverage, 1.0, 0.75 * edge), 1.0);
}

//!HOOK OUTPUT
//!BIND HOOKED
//!DESC Connected 2x2: Ultra-Ultra 1x1 finish

float connectedLuma(vec2 offset) {
    return dot(HOOKED_tex(HOOKED_pos + offset * HOOKED_pt).rgb,
               vec3(0.2126, 0.7152, 0.0722));
}

vec4 hook() {
    vec3 pixel = HOOKED_tex(HOOKED_pos).rgb;
    float y = dot(pixel, vec3(0.2126, 0.7152, 0.0722));
    vec2 p = floor(HOOKED_pos * HOOKED_size);
    float rank = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
    float ink = smoothstep(-0.2, 0.2, 1.3 * y - rank);
    vec3 fill = pixel * mix(0.24, 1.0, ink);

    float tl = connectedLuma(vec2(-1, -1)), t = connectedLuma(vec2(0, -1)), tr = connectedLuma(vec2(1, -1));
    float l  = connectedLuma(vec2(-1, 0)), r = connectedLuma(vec2(1, 0));
    float bl = connectedLuma(vec2(-1, 1)), b = connectedLuma(vec2(0, 1)), br = connectedLuma(vec2(1, 1));
    vec2 g = (10.0 * vec2(r - l, b - t)
            + 3.0 * vec2(tr + br - tl - bl, bl + br - tl - tr)) / 16.0;
    float detail = y - 0.25 * (l + r + t + b);
    float edge = smoothstep(0.025, 0.15, max(length(g), 2.0 * abs(detail)));
    vec3 contour = clamp(pixel + 0.5 * detail, 0.0, 1.0);
    // Half-strength finish avoids crushing shadows already shaded by the 2x2 pass.
    return vec4(mix(pixel, mix(fill, contour, edge), 0.5), 1.0);
}

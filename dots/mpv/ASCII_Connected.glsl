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
//!DESC Connected 2x2: join strokes and sharpen contours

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
    float straight = max(bridge(l, r, y), bridge(t, b, y));
    float diagonal = max(bridge(tl, br, y), bridge(tr, bl, y));
    // Leave a faint 2x2 texture where a gap was filled.
    float ink = max(c.x, 0.82 * max(straight, diagonal));

    // Ultra's Scharr normal, continuous instead of quantized to four glyphs.
    vec2 g = (10.0 * vec2(r.y - l.y, b.y - t.y)
            + 3.0 * vec2(tr.y + br.y - tl.y - bl.y, bl.y + br.y - tl.y - tr.y)) / 16.0;
    float detail = y - 0.25 * (l.y + r.y + t.y + b.y);
    float edge = smoothstep(0.018, 0.14, max(length(g), 2.0 * abs(detail)));

    // Limit overshoot on hard edges. Keep the original pixel color between marks.
    float lo = min(min(l.y, r.y), min(t.y, b.y));
    float hi = max(max(l.y, r.y), max(t.y, b.y));
    float limit = min(0.055, 0.22 * (hi - lo));
    float boost = clamp(0.9 * detail, -limit, limit) * edge;
    vec3 sharp = clamp(pixel + boost, 0.0, 1.0);
    return vec4(sharp * mix(0.82 + 0.18 * ink, 1.0, edge), 1.0);
}

//!HOOK MAIN
//!BIND HOOKED
//!DESC Hybrid: contrast-limited luma sharpening

float brightness(vec3 rgb) {
    return dot(rgb, vec3(0.2126, 0.7152, 0.0722));
}

vec4 hook() {
    vec4 src = HOOKED_tex(HOOKED_pos);
    float y = brightness(src.rgb);
    float n = brightness(HOOKED_texOff(vec2(0, -2)).rgb);
    float s = brightness(HOOKED_texOff(vec2(0,  2)).rgb);
    float e = brightness(HOOKED_texOff(vec2( 2, 0)).rgb);
    float w = brightness(HOOKED_texOff(vec2(-2, 0)).rgb);
    float lo = min(y, min(min(n, s), min(e, w)));
    float hi = max(y, max(max(n, s), max(e, w)));
    // Suppress noise in flat areas and halos across large contrast jumps.
    float gain = 0.95 * smoothstep(0.012, 0.065, hi - lo)
                      * (1.0 - 0.8 * smoothstep(0.20, 0.55, hi - lo));
    float boost = gain * (y - 0.25 * (n + s + e + w));
    float limit = min(0.04, 0.16 * (hi - lo));
    return vec4(src.rgb + clamp(boost, -limit, limit), src.a);
}

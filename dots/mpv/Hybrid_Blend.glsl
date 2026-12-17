//!HOOK MAIN
//!BIND HOOKED
//!BIND RESTORED
//!DESC Hybrid: protect fine texture during Anime4K restoration

vec4 hook() {
    vec4 src = HOOKED_tex(HOOKED_pos);
    vec3 restored = RESTORED_tex(RESTORED_pos).rgb;
    const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
    vec3 neighbors = HOOKED_texOff(vec2(-1, 0)).rgb + HOOKED_texOff(vec2(1, 0)).rgb
                   + HOOKED_texOff(vec2(0, -1)).rgb + HOOKED_texOff(vec2(0, 1)).rgb;
    float detail = abs(dot(src.rgb - 0.25 * neighbors, luma));
    // Keep more of the FSRCNNX result on thin lines, hair and foliage.
    float strength = mix(0.80, 0.28, smoothstep(0.008, 0.055, detail));
    vec3 correction = clamp(restored - src.rgb, -0.08, 0.08);
    return vec4(src.rgb + strength * correction, src.a);
}

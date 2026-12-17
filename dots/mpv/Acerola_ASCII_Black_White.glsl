//!TEXTURE ASCII_FONT
//!SIZE 2 32
//!FORMAT rgba8
//!FILTER NEAREST
0000000000000000000000000004000000000400000400000000000e000000000000001f000000000004041f0404000000110a040a110000000a041f040a0000000e1111110e00000e11111111110e000e110e110e110e000e11110e11110e00111b1515111111000e111d151d010e000a0a1f0a1f0a0a0011111f151f111100111b1f151f1b110004040404040404040000003f000000000000000000001f001f00000000000000101008040402010101010204040810100e02020202020e000e08080808080e0000001f001f000000010101010101010110101010101010100101010101011f001f101010101010001f010101010100000010101010101f00

//!HOOK OUTPUT
//!BIND HOOKED
//!BIND ASCII_FONT
//!SAVE ASCII_CELLS
//!WIDTH HOOKED.w 2.5 + 6 /
//!HEIGHT HOOKED.h 3.5 + 8 /
//!COMPONENTS 1
//!DESC ASCII: match tone and shape per 6x8 cell

// mpv rounds dimensions to nearest. Half-cell offsets round partial cells up.
// Each font entry is eight row bytes, top first, low bit on the left.
// 0-16: space . : - — + x * o O 8 8 M @ # W dense M
// 17-31: verticals, horizontals, diagonals, brackets, = and corners.
// Compare 3x4 patches of 2x2 pixel averages, including reversed ink.
vec4 asciiColumn(vec2 origin, float x) {
    vec4 y;
    for (int i = 0; i < 4; ++i) {
        vec2 uv = (origin + vec2(x, 2 * i + 1)) * HOOKED_pt;
        y[i] = dot(HOOKED_tex(uv).rgb, vec3(0.2126, 0.7152, 0.0722));
    }
    return clamp(y, 0.0, 1.0);
}

vec4 coverage(uvec4 even, uvec4 odd, uint shift) {
    uvec4 a = even >> shift;
    uvec4 b = odd >> shift;
    return 0.25 * vec4((a & 1u) + ((a >> 1u) & 1u) +
                       (b & 1u) + ((b >> 1u) & 1u));
}

vec4 hook() {
    vec2 cell = floor(HOOKED_pos * ceil(HOOKED_size / vec2(6, 8)));
    vec2 origin = cell * vec2(6, 8);
    vec4 l = asciiColumn(origin, 1.0);
    vec4 m = asciiColumn(origin, 3.0);
    vec4 r = asciiColumn(origin, 5.0);
    float mean = dot(l + m + r, vec4(1.0 / 12.0));
    l -= mean;
    m -= mean;
    r -= mean;
    float variance = (dot(l,l) + dot(m,m) + dot(r,r)) / 12.0;
    float detail = smoothstep(0.0004, 0.012, variance);

    // Screen-locked ordered dithering breaks up bands without temporal noise.
    const float bayer[16] = float[16](0,8,2,10, 12,4,14,6, 3,11,1,9, 15,7,13,5);
    int index = int(mod(cell.x, 4.0)) + 4 * int(mod(cell.y, 4.0));
    float tone = clamp((mean - 0.5) * 1.08 + 0.5 + (bayer[index] - 7.5) * 0.004, 0.0, 1.0);
    float best = 2.0;
    int code = 0;
    for (int i = 0; i < 32; ++i) {
        uvec4 top = uvec4(texelFetch(ASCII_FONT, ivec2(0, i), 0) * 255.0 + 0.5);
        uvec4 bot = uvec4(texelFetch(ASCII_FONT, ivec2(1, i), 0) * 255.0 + 0.5);
        uvec4 even = uvec4(top.xz, bot.xz);
        uvec4 odd = uvec4(top.yw, bot.yw);
        vec4 a = coverage(even, odd, 0u);
        vec4 b = coverage(even, odd, 2u);
        vec4 c = coverage(even, odd, 4u);
        float ink = dot(a + b + c, vec4(1.0 / 12.0));
        float power = (dot(a,a) + dot(b,b) + dot(c,c)) / 12.0 - ink * ink;
        float correlation = (dot(l,a) + dot(m,b) + dot(r,c)) / 12.0;
        // Centered squared error: reversing ink only changes correlation's sign.
        vec2 delta = tone - vec2(ink, 1.0 - ink);
        vec2 cost = delta * delta + detail * 0.65 * (power + 2.0 * vec2(-correlation, correlation));
        float score = min(cost.x, cost.y) + (i >= 17 ? 0.002 : 0.0);
        if (score < best) {
            best = score;
            code = i + (cost.y < cost.x ? 32 : 0);
        }
    }
    return vec4(float(code) / 63.0, 0.0, 0.0, 1.0);
}

//!HOOK OUTPUT
//!BIND HOOKED
//!BIND ASCII_CELLS
//!BIND ASCII_FONT
//!DESC ASCII: pixel-perfect monochrome type

vec4 hook() {
    ivec2 pixel = ivec2(HOOKED_pos * HOOKED_size);
    ivec2 cell = pixel / ivec2(6, 8);
    ivec2 p = pixel - cell * ivec2(6, 8);
    int code = int(texelFetch(ASCII_CELLS_raw, cell, 0).r * 63.0 + 0.5);
    vec4 rows = texelFetch(ASCII_FONT, ivec2(p.y / 4, code & 31), 0);
    int row = int(rows[p.y & 3] * 255.0 + 0.5);
    float ink = float(((row >> p.x) & 1) ^ (code >> 5));
    return vec4(vec3(ink), 1.0);
}

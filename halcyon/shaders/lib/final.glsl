// Insanity, glow, colour grade, vignette and grain
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex5;
uniform float viewWidth;
uniform float viewHeight;
uniform float currentPlayerHealth;
uniform int isEyeInWater;

#ifdef BLOOM
const bool colortex0MipmapEnabled = true;
#endif

varying vec2 texcoord;

#ifdef BLOOM
// only bright, warm or glowing things bloom
vec3 glowSample(vec2 uv, float lod) {
    vec3 c = texture2D(colortex0, uv, lod).rgb; // third value picks the mip level
    float warm = clamp((c.r - c.b) * 1.5, 0.0, 1.0);
    return c * smoothstep(0.38, 0.80, luma(c)) * (0.25 + 0.75 * warm);
}
#endif

#ifdef SMOOTH_EDGES
// blur along jagged edges only (the idea behind FXAA), flat areas stay sharp
vec3 smoothEdges(vec2 uv) {
    vec2 px = vec2(1.0 / viewWidth, 1.0 / viewHeight);
    vec3 mid = texture2D(colortex0, uv).rgb;
    float m = luma(mid);
    float nw = luma(texture2D(colortex0, uv + px * vec2(-0.5, 0.5)).rgb);
    float ne = luma(texture2D(colortex0, uv + px * vec2(0.5, 0.5)).rgb);
    float sw = luma(texture2D(colortex0, uv + px * vec2(-0.5, -0.5)).rgb);
    float se = luma(texture2D(colortex0, uv + px * vec2(0.5, -0.5)).rgb);
    float low = min(m, min(min(nw, ne), min(sw, se)));
    float high = max(m, max(max(nw, ne), max(sw, se)));
    if (high - low < max(0.05, high * 0.14)) return mid;
    vec2 along = vec2((sw + se) - (nw + ne), (nw + sw) - (ne + se));
    along /= min(abs(along.x), abs(along.y)) + 0.03;
    along = clamp(along, -4.0, 4.0) * px;
    vec3 blur = 0.5 * (texture2D(colortex0, uv - along * 0.17).rgb + texture2D(colortex0, uv + along * 0.17).rgb);
    return mix(mid, blur, 0.85);
}
#endif

void main() {
    // insanity grows in the dark and when badly hurt
    float dark = 1.0 - smoothstep(20.0, 150.0, float(eyeBrightnessSmooth.y));
    float hurt = currentPlayerHealth >= 0.0 ? 1.0 - smoothstep(0.15, 0.5, currentPlayerHealth) : 0.0;
    float mad = clamp(dark * 0.5 + hurt, 0.0, 1.0) * 0.5 * float(INSANITY) * (STYLE == 1 ? 1.0 : 0.0);

    vec2 fromMid = texcoord - 0.5;
    vec2 uv = texcoord;
    uv += fromMid * sin(frameTimeCounter * 1.4) * 0.008 * mad;
    uv.x += sin(texcoord.y * 18.0 + frameTimeCounter * 2.2) * 0.0022 * mad;
    vec2 split = fromMid * 0.012 * mad;
#ifdef UNDERWATER_WOBBLE
    if (isEyeInWater == 1) {
        uv += vec2(sin(uv.y * 24.0 + frameTimeCounter * 2.1), cos(uv.x * 19.0 + frameTimeCounter * 1.7)) * 0.0022;
        uv = clamp(uv, 0.001, 0.999);
    }
#endif
#ifdef SMOOTH_EDGES
    vec3 col = smoothEdges(uv);
#else
    vec3 col = texture2D(colortex0, uv).rgb;
#endif
    if (mad > 0.001) {
        col.r = texture2D(colortex0, uv + split).r;
        col.b = texture2D(colortex0, uv - split).b;
    }

#ifdef BLOOM
    vec3 bloom = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        float lod = 1.5 + float(i) * 1.2;
        vec2 o = vec2(exp2(lod) / viewWidth, exp2(lod) / viewHeight) * 0.75;
        bloom += (glowSample(uv + o, lod) + glowSample(uv - o, lod)
                + glowSample(uv + vec2(o.x, -o.y), lod) + glowSample(uv + vec2(-o.x, o.y), lod)) * 0.25;
    }
    col += bloom * 0.34 * BLOOM_STRENGTH * (1.0 - 0.6 * luma(col));
#endif

    // ---- brightness ----
#ifdef AUTO_BRIGHTNESS
    vec2 stored = texture2D(colortex5, vec2(0.5)).rg;
    float exposure = (stored.x + stored.y / 255.0) * 4.0;
    col *= exposure > 0.05 ? exposure : 1.0;
#endif
    col *= BRIGHTNESS;
    // soft shoulder so bright things don't turn flat white
    vec3 over = max(col - 0.80, 0.0);
    col = min(col, vec3(0.80)) + 0.20 * (1.0 - exp(-over / 0.20));

    // ---- colour ----
    float g = luma(col);
#if STYLE == 1
    // drained colour; warm light and blood stay rich
    float warm = clamp((col.r - max(col.b, col.g * 0.85)) * 3.5, 0.0, 1.0);
    col = mix(vec3(g), col, mix(0.62, 1.08, warm) * SATURATION);
    // shadows lean toward the chosen theme
    vec3 theme = themeTint();
    theme /= max(luma(theme), 0.2);
    col *= mix(theme, vec3(1.0), smoothstep(0.05, 0.70, g));
    col = mix(col, col * col * (3.0 - 2.0 * col), 0.22 * smoothstep(0.10, 0.45, g));
#elif STYLE == 2
    // cinematic: teal shadows, warm highlights, firmer contrast
    col = mix(vec3(g), col, 1.10 * SATURATION);
    col *= mix(vec3(0.86, 1.02, 1.12), vec3(1.10, 1.00, 0.87), smoothstep(0.08, 0.65, g));
    col = mix(col, col * col * (3.0 - 2.0 * col), 0.36 * smoothstep(0.08, 0.45, g));
#else
    // natural: lively colour (stronger on dull pixels), gentle contrast, warm light
    float spread = max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b));
    col = mix(vec3(g), col, (1.0 + 0.22 * (1.0 - spread)) * SATURATION);
    col *= mix(vec3(0.97, 0.99, 1.04), vec3(1.03, 1.00, 0.96), smoothstep(0.15, 0.75, g));
    col = mix(col, col * col * (3.0 - 2.0 * col), 0.20);
#endif
    col = (col - 0.5) * CONTRAST + 0.5 + (1.0 - CONTRAST) * -0.12;
    col = max(col, 0.0);

    float edge = dot(fromMid, fromMid);
    col *= 1.0 - edge * VIGNETTE * (STYLE == 1 ? 0.70 : STYLE == 2 ? 0.42 : 0.24);

    // creeping darkness at the sides
    float creep = sin(texcoord.y * 7.0 + frameTimeCounter * 0.7) * sin(texcoord.y * 13.0 - frameTimeCounter * 0.43);
    col *= 1.0 - smoothstep(0.30, 0.52, abs(fromMid.x) + creep * 0.04) * mad * 0.45;

    // soft heartbeat when badly hurt
#if INSANITY > 0 && STYLE == 1
    float beat = exp(-fract(frameTimeCounter * 1.3) * 9.0);
    col = mix(col, vec3(0.28, 0.0, 0.0), clamp(edge * 1.6 * hurt * (0.35 + beat), 0.0, 0.6));
#endif

    float n = hash(gl_FragCoord.xy + fract(frameTimeCounter) * 91.7) - 0.5;
    col += n * (1.0 / 255.0 + 0.022 * float(GRAIN) * (STYLE == 1 ? 1.0 : 0.0) * (1.0 - 0.6 * clamp(g, 0.0, 1.0)));

    gl_FragData[0] = vec4(clamp(col, 0.0, 1.0), 1.0);
}

#version 120
#include "/lib/settings.glsl"

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
uniform vec3 sunPosition;
uniform vec3 upPosition;
uniform float viewWidth;
uniform float viewHeight;
uniform float rainStrength;

varying vec2 texcoord;

void main() {
    vec3 col = texture2D(colortex0, texcoord).rgb;
    vec2 px = 1.0 / vec2(viewWidth, viewHeight);

#ifdef BLOOM
    // soft glow around bright things (torches, sun, lit lava)
    vec3 glow = vec3(0.0);
    for (int i = 0; i < 8; i++) {
        float a = float(i) * 0.785398;
        vec2 d = vec2(cos(a), sin(a));
        vec3 s1 = texture2D(colortex0, texcoord + d * px * 6.0).rgb;
        glow += s1 * smoothstep(0.78, 1.0, dot(s1, vec3(0.299, 0.587, 0.114)));
#if BLOOM_QUALITY >= 2
        vec3 s2 = texture2D(colortex0, texcoord + d * px * 14.0).rgb;
        glow += s2 * smoothstep(0.78, 1.0, dot(s2, vec3(0.299, 0.587, 0.114)));
#endif
    }
#if BLOOM_QUALITY >= 2
    col += glow * 0.07;
#else
    col += glow * 0.11;
#endif
#endif

#ifdef SUN_RAYS
    // light shafts: blur bright sky toward the sun
    vec4 sp = gbufferProjection * vec4(sunPosition, 1.0);
    if (sp.w > 0.0) {
        vec2 sunUV = sp.xy / sp.w * 0.5 + 0.5;
        float h = dot(normalize(sunPosition), normalize(upPosition));
        float dayAmt = smoothstep(-0.05, 0.2, h) * (1.0 - rainStrength);
        vec2 delta = (sunUV - texcoord) * (0.9 / 12.0);
        vec2 uv = texcoord;
        vec3 rays = vec3(0.0);
        for (int i = 0; i < 12; i++) {
            uv += delta;
            vec2 c = clamp(uv, 0.0, 1.0);
            float sky = step(0.9999, texture2D(depthtex0, c).r);
            rays += texture2D(colortex0, c).rgb * sky;
        }
        rays /= 12.0;
        float near = clamp(1.0 - length(sunUV - texcoord) * 0.9, 0.0, 1.0);
        col += rays * vec3(1.0, 0.92, 0.8) * near * dayAmt * 0.45;
    }
#endif

    // color grading
    float lum = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(vec3(lum), col, SATURATION);
    col = (col - 0.5) * CONTRAST + 0.5;
    // rain makes everything grayer and darker
    col = mix(col, vec3(dot(col, vec3(0.299, 0.587, 0.114))) * 0.9, rainStrength * 0.35);
    vec2 v = texcoord - 0.5;
    col *= 1.0 - dot(v, v) * VIGNETTE;

    gl_FragData[0] = vec4(clamp(col, 0.0, 1.0), 1.0);
}

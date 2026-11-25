#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D texture;
uniform sampler2D lightmap;
#ifdef SHADOWS
uniform sampler2D shadowtex1;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
#endif
uniform mat4 gbufferModelViewInverse;
uniform vec3 shadowLightPosition;
uniform vec3 fogColor;
uniform vec3 skyColor;
uniform vec3 cameraPosition;
uniform float far;
uniform float rainStrength;
uniform float frameTimeCounter;

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying vec3 viewPos;
varying vec3 normalView;
varying float waterFlag;

#if SHADOW_SOFTNESS == 0
    #define SH_R 0
    #define SH_SPREAD 1.0
#elif SHADOW_SOFTNESS == 1
    #define SH_R 1
    #define SH_SPREAD 1.0
#else
    #define SH_R 1
    #define SH_SPREAD 2.2
#endif

#ifdef SHADOWS
float shadowLookup(vec3 sc, float bias) {
    float texel = 1.0 / float(shadowMapResolution);
    float s = 0.0;
    for (int x = -SH_R; x <= SH_R; x++) {
        for (int y = -SH_R; y <= SH_R; y++) {
            vec2 uv = sc.xy + vec2(float(x), float(y)) * texel * SH_SPREAD;
            s += step(sc.z - bias, texture2D(shadowtex1, uv).r);
        }
    }
    return s / float((2 * SH_R + 1) * (2 * SH_R + 1));
}
#endif

void main() {
    vec4 albedo = texture2D(texture, texcoord) * glcolor;
#ifdef CUTOUT
    if (albedo.a < 0.1) discard;
#endif

    vec3 N = normalize(normalView);
    vec3 L = normalize(shadowLightPosition);
    float h = getSunHeight();
    float day = smoothstep(-0.08, 0.12, h);
    vec3 sunCol = getSunColor(h);
    float ndl = max(dot(N, L), 0.0);
    float skyAccess = smoothstep(0.80, 0.95, lmcoord.y);
    float wet = 1.0 - rainStrength * 0.85;

    // vanilla light (sky + torches), with the warm torch glow
    vec3 lm = texture2D(lightmap, lmcoord).rgb;
#ifdef COLORED_LIGHT
    float torch = smoothstep(0.3, 1.0, lmcoord.x) * (1.0 - 0.7 * lmcoord.y);
    lm *= mix(vec3(1.0), vec3(1.25, 1.0, 0.7), clamp(torch * LIGHT_WARMTH, 0.0, 1.0));
#endif

    // sun shadows
    float shadow = 1.0;
#ifdef SHADOWS
    if (ndl > 0.0 && skyAccess > 0.0) {
        vec3 worldPos = (gbufferModelViewInverse * vec4(viewPos + N * 0.08, 1.0)).xyz;
        vec3 sp = (shadowProjection * (shadowModelView * vec4(worldPos, 1.0))).xyz;
        sp = distortShadow(sp) * 0.5 + 0.5;
        if (sp.x > 0.0 && sp.x < 1.0 && sp.y > 0.0 && sp.y < 1.0 && sp.z < 1.0) {
            float bias = 0.0008 + 0.0012 * (1.0 - ndl);
            float lit = shadowLookup(sp, bias);
            float fade = 1.0 - smoothstep(0.75, 1.0, length(worldPos.xz) / shadowDistance);
            shadow = mix(1.0, lit, fade);
        }
    }
#endif

    // soft cool light in the shade, warm sun where it hits
    vec3 ambient = lm * 0.58;
    ambient *= mix(vec3(1.0), vec3(0.90, 0.96, 1.08), skyAccess * day);
    vec3 direct = sunCol * (ndl * shadow * skyAccess * 0.45 * wet);
    vec3 light = ambient + direct;

#ifdef IS_WATER
    float specAmt = 0.0;
    if (waterFlag > 0.5) {
        vec3 nW = mat3(gbufferModelViewInverse) * N;
        if (nW.y > 0.9) {
            vec3 viewW  = mat3(gbufferModelViewInverse) * normalize(viewPos);
            vec3 worldP = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz + cameraPosition;
            float t = frameTimeCounter;
            vec3 wn = vec3(0.0, 1.0, 0.0);
            wn.x += sin(worldP.x * 1.7 + t * 1.3 + worldP.z * 0.9) * 0.06 + sin(worldP.z * 3.1 - t * 1.9) * 0.03;
            wn.z += cos(worldP.z * 1.5 + t * 1.1 + worldP.x * 0.7) * 0.06 + cos(worldP.x * 2.7 + t * 1.7) * 0.03;
            wn = normalize(wn);
            float fres = pow(1.0 - clamp(dot(-viewW, wn), 0.0, 1.0), 3.0);
            vec3 sunW = mat3(gbufferModelViewInverse) * L;
            specAmt = pow(max(dot(reflect(viewW, wn), sunW), 0.0), 150.0) * day * (1.0 - rainStrength) * shadow;
            vec3 skyRefl = mix(fogColor, skyColor, 0.6);
            albedo.rgb *= vec3(0.75, 0.95, 1.0);
            albedo.rgb = mix(albedo.rgb, skyRefl, fres * 0.55);
            albedo.a = clamp(albedo.a + fres * 0.25, 0.0, 1.0);
        }
    }
#endif

    vec3 color = albedo.rgb * light;
#ifdef IS_WATER
    color += sunCol * specAmt * 1.2;
#endif

    float dist = length(viewPos);
    float fog = smoothstep(far * FOG_START, far, dist);
    color = mix(color, fogColor, fog);

    gl_FragData[0] = vec4(color, albedo.a);
}

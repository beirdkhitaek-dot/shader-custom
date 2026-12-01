// Ultra Light: lightmap lighting, no shadows and no extra passes. Fog comes from the vertex shader.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D texture;
uniform vec4 entityColor;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
uniform float nightVision;

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying float blockFlag;
varying float handAway;
varying vec3 fogTint;
varying float fogAmount;
varying vec3 styleTint;

/* DRAWBUFFERS:0 */
void main() {
    vec4 albedo = texture2D(texture, texcoord) * vec4(glcolor.rgb, 1.0);
    albedo.a *= glcolor.a;
#ifdef CUTOUT
    if (albedo.a < 0.1) discard;
#endif
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);

    float sky = clamp((lmcoord.y - 0.03) * 1.07, 0.0, 1.0);
    float blk = clamp((lmcoord.x - 0.03) * 1.07, 0.0, 1.0);

#if defined(NETHER)
    vec3 skyLight = vec3(0.34, 0.20, 0.18);
    sky = 1.0;
#elif defined(END)
    vec3 skyLight = vec3(0.26, 0.20, 0.34);
    sky = 1.0;
#elif defined(MOD_DIM)
    vec3 skyLight = vec3(0.45, 0.46, 0.50);
#else
    float day = dayAmount();
    vec3 skyLight = mix(vec3(0.13, 0.175, 0.30), vec3(0.78, 0.82, 0.92), day);
    skyLight = mix(skyLight, vec3(0.62, 0.52, 0.55), duskAmount() * 0.6);
    skyLight *= 1.0 - 0.25 * rainStrength;
#endif
    vec3 light = skyLight * sky * sky;

    // torches, and the one in your hand
    float torch = blk * blk * (0.4 + 0.6 * blk);
#ifdef HAND_LIGHT
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    if (held > 0.0) torch = max(torch, clamp(1.0 - handAway / (held * 1.25), 0.0, 1.0) * (held / 15.0));
#endif
    vec3 flame = mix(vec3(0.95), vec3(1.15, 0.68, 0.30), TORCH_WARMTH);
    light += flame * (TORCH_STRENGTH * 1.25) * torch;
    light = max(light, vec3(0.025 + 0.35 * nightVision));

    vec3 lit = albedo.rgb * light * BRIGHTNESS;
    if (blockFlag > 1.5 && blockFlag < 3.5) lit = max(lit, albedo.rgb * 1.1);

#if STYLE == 1
    lit *= styleTint * 0.75;
    lit = mix(vec3(dot(lit, vec3(0.3, 0.59, 0.11))), lit, 0.6);
#elif STYLE == 2
    lit = mix(vec3(dot(lit, vec3(0.3, 0.59, 0.11))), lit, 0.9);
    lit = lit * lit * (3.0 - 2.0 * lit) * 0.35 + lit * 0.65;
#endif

#ifdef IS_WATER
    if (blockFlag > 0.5 && blockFlag < 1.5) {
        lit = albedo.rgb * vec3(0.20, 0.42, 0.50) * max(light, vec3(0.3));
        albedo.a = 0.62;
    }
#endif

    gl_FragData[0] = vec4(mix(lit, fogTint, fogAmount), albedo.a);
}

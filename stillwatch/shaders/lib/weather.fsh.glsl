#include "/lib/settings.glsl"
#include "/lib/common.glsl"
uniform sampler2D texture;
varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying float away;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;

// light from torches around and in your hand, falling on drops and flakes
vec3 lampLight(float block) {
    float amount = block * block * 0.55;
#ifdef HAND_LIGHT
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    if (held > 0.0) {
        float reach = clamp(1.0 - away / (held * 1.25), 0.0, 1.0);
        // only drops close to your hand catch much of it
        amount = max(amount, reach * reach * (held / 15.0) * 0.55);
    }
#endif
    // water and snow only pick up a hint of the flame colour, or rain looks like sparks
    vec3 tint = mix(vec3(0.92, 0.90, 0.88), vec3(1.15, 0.66, 0.28), TORCH_WARMTH);
    return mix(tint, vec3(luma(tint)), 0.65) * TORCH_STRENGTH * amount;
}

/* DRAWBUFFERS:0 */
void main() {
    vec4 c = texture2D(texture, texcoord) * glcolor;
#ifdef BIOME_WEATHER
    if (c.a < 0.01) discard;
    // snow flakes are white, rain drops are blue
    float flake = smoothstep(0.55, 0.85, c.r);
    vec3 lamp = lampLight(lmcoord.x);
    vec3 bright = vec3(0.10 + 0.55 * dayAmount() * lmcoord.y) + lamp;
    c.rgb = mix(vec3(0.72, 0.79, 0.90), vec3(1.05), flake) * bright;
    c.a *= mix(0.42, 0.85, flake) * (1.0 + 0.25 * min(luma(lamp), 1.0));
#endif
#ifdef CHRISTMAS
    // cut the rain streaks into soft, slow flakes (snow is left alone)
    if (texture2D(texture, texcoord).r < 0.65) {
        vec2 g = texcoord * vec2(5.0, 20.0);
        vec2 cell = floor(g);
        vec2 at = vec2(hash(cell + 2.0), hash(cell + 9.0)) * 0.5 + 0.25;
        c.rgb = vec3(0.95, 0.97, 1.0) * (vec3(0.25 + 0.70 * dayAmount() * lmcoord.y) + 0.9 * lampLight(lmcoord.x));
        c.a = smoothstep(0.30, 0.10, length(fract(g) - at)) * step(0.45, hash(cell)) * 0.9;
    }
#endif
    gl_FragData[0] = c;
}

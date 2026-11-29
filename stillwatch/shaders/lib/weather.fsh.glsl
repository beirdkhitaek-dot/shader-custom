#include "/lib/settings.glsl"
#include "/lib/common.glsl"
uniform sampler2D texture;
varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;

/* DRAWBUFFERS:0 */
void main() {
    vec4 c = texture2D(texture, texcoord) * glcolor;
#ifdef BIOME_WEATHER
    if (c.a < 0.01) discard;
    // snow flakes are white, rain drops are blue
    float flake = smoothstep(0.55, 0.85, c.r);
    float bright = 0.10 + 0.55 * dayAmount() * lmcoord.y + 0.45 * lmcoord.x * lmcoord.x;
    c.rgb = mix(vec3(0.72, 0.79, 0.90), vec3(1.05), flake) * bright;
    c.a *= mix(0.42, 0.85, flake);
#endif
    gl_FragData[0] = c;
}

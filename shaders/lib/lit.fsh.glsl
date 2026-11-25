#include "/lib/settings.glsl"

uniform sampler2D texture;
uniform sampler2D lightmap;
uniform vec3 fogColor;
uniform float far;

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying float viewDist;

void main() {
    vec4 color = texture2D(texture, texcoord) * glcolor;
#ifdef CUTOUT
    if (color.a < 0.1) discard;
#endif

    vec3 light = texture2D(lightmap, lmcoord).rgb;

#ifdef COLORED_LIGHT
    // warm glow from torches/lava, weaker in daylight
    float torch = smoothstep(0.3, 1.0, lmcoord.x) * (1.0 - 0.7 * lmcoord.y);
    light *= mix(vec3(1.0), vec3(1.25, 1.0, 0.7), clamp(torch * LIGHT_WARMTH, 0.0, 1.0));
#endif

    color.rgb *= light;

    float fog = smoothstep(far * FOG_START, far, viewDist);
    color.rgb = mix(color.rgb, fogColor, fog);

    gl_FragData[0] = color;
}

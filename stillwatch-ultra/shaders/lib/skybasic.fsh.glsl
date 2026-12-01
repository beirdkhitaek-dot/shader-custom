// Ultra Light sky: one colour function, the game draws the sun, moon and stars
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
uniform vec3 skyColor;
uniform vec3 fogColor;
uniform mat4 gbufferProjectionInverse;
uniform float viewWidth;
uniform float viewHeight;
varying vec4 glcolor;

/* DRAWBUFFERS:0 */
void main() {
    // stars are drawn in plain grey
    if (glcolor.r == glcolor.g && glcolor.g == glcolor.b && glcolor.r > 0.0) {
        gl_FragData[0] = glcolor;
        return;
    }
    vec4 v = gbufferProjectionInverse * vec4(gl_FragCoord.xy / vec2(viewWidth, viewHeight) * 2.0 - 1.0, 1.0, 1.0);
#if defined(NETHER) || defined(END) || defined(MOD_DIM)
    float up = max(dot(normalize(v.xyz / v.w), normalize(upPosition)), 0.0);
    gl_FragData[0] = vec4(mix(skyColor, fogColor, 0.25 / (up * up + 0.25)), 1.0);
#else
    gl_FragData[0] = vec4(airColor(normalize(mat3(gbufferModelViewInverse) * (v.xyz / v.w)), fogColor), 1.0);
#endif
}

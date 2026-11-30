// Paints the sky before water, rain and particles are drawn on top of it
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/sky.glsl"

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjectionInverse;
uniform vec3 fogColor;

varying vec2 texcoord;

#ifdef WATER_REFLECT
/* DRAWBUFFERS:04 */
#else
/* DRAWBUFFERS:0 */
#endif
void main() {
    vec3 col = texture2D(colortex0, texcoord).rgb;
#if SKY_SOURCE == 0 && !defined(MOD_DIM)
    if (texture2D(depthtex0, texcoord).r >= 1.0) {
        vec4 v = gbufferProjectionInverse * vec4(vec3(texcoord, 1.0) * 2.0 - 1.0, 1.0);
        col = worldSky(normalize(mat3(gbufferModelViewInverse) * (v.xyz / v.w)), fogColor, true);
    }
#endif
    gl_FragData[0] = vec4(col, 1.0);
#ifdef WATER_REFLECT
    gl_FragData[1] = vec4(col, 1.0);
#endif
}

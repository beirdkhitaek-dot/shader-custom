// Ultra Light: everything is worked out per vertex, so the pixel shader has almost nothing to do.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

#if defined(IS_TERRAIN) || defined(IS_WATER)
attribute vec4 mc_Entity;
#endif
#ifdef IS_TERRAIN
attribute vec2 mc_midTexCoord;
#ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
attribute vec4 at_midBlock;
#endif
#endif
uniform mat4 gbufferModelView;
uniform vec3 cameraPosition;
uniform vec3 fogColor;
uniform float far;
uniform int isEyeInWater;

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying float blockFlag; // 1 = water, 2 and 3 = glows by itself
varying float handAway;  // distance from the camera, for the light in your hand
varying vec3 fogTint;
varying float fogAmount;
varying vec3 styleTint;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    glcolor  = gl_Color;

    vec4 pos = gl_ModelViewMatrix * gl_Vertex;

#if defined(IS_TERRAIN) && defined(WAVING_PLANTS)
    int id = int(mc_Entity.x + 0.5);
    if (id == 10011) id = 10001;
    if (id >= 10012 && id <= 10014) id = 10002;
    if (id == 10001 || id == 10002 || id == 10006 || id == 10007) {
        vec3 world = (gbufferModelViewInverse * pos).xyz + cameraPosition;
        float t = frameTimeCounter;
        float weight = 0.5;
        float top = (gl_MultiTexCoord0.t < mc_midTexCoord.t) ? 1.0 : 0.0;
        if (id == 10002) weight = top;
        if (id == 10006) weight = top * 0.5;
        if (id == 10007) weight = 0.5 + top * 0.5;
        float gust = 0.7 + 0.6 * sin(t * 0.9 - world.x * 0.11 - world.z * 0.07);
        vec3 push = vec3(sin(t * 1.7 + world.x * 0.8 + world.z * 0.6), 0.0, cos(t * 1.3 + world.z * 0.8 + world.x * 0.5))
                  * 0.05 * gust * (1.0 + rainStrength);
        pos.xyz += mat3(gbufferModelView) * (push * WIND * weight);
    }
#endif

#if defined(IS_WATER) && defined(WATER_WAVES)
    if (int(mc_Entity.x + 0.5) == 10003) {
        vec3 w = (gbufferModelViewInverse * pos).xyz + cameraPosition;
        if (fract(w.y + 0.001) > 0.05) {
            float wave = sin(frameTimeCounter * 1.3 + w.x * 0.9 + w.z * 0.4) * 0.6
                       + sin(frameTimeCounter * 1.9 + w.z * 1.3 - w.x * 0.5) * 0.4;
            pos.xyz += mat3(gbufferModelView) * vec3(0.0, (wave - 1.0) * 0.030 * WAVE_HEIGHT, 0.0);
        }
    }
#endif

    blockFlag = 0.0;
#if defined(IS_TERRAIN) || defined(IS_WATER)
    int kind = int(mc_Entity.x + 0.5);
    if (kind == 10003) blockFlag = 1.0;
    if (kind == 10004) blockFlag = 2.0;
    if (kind == 10005) blockFlag = 3.0;
#if defined(IS_TERRAIN) && defined(IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE)
    if (blockFlag < 0.5 && at_midBlock.w > 9.5) blockFlag = 3.0;
#endif
#endif

    float dist = length(pos.xyz);
    handAway = dist;

    // fog: fades into the colour of the sky behind it
#if defined(NETHER) || defined(END) || defined(MOD_DIM)
    fogTint = fogColor;
    float reach = far;
#else
    fogTint = airColor(normalize(mat3(gbufferModelViewInverse) * pos.xyz), fogColor);
    float reach = far * (0.95 - 0.35 * rainStrength);
#endif
    float x = dist / reach;
    fogAmount = clamp(x * x * sqrt(x) * FOG_DENSITY, 0.0, 1.0);
    if (isEyeInWater == 1) {
        fogTint = vec3(0.04, 0.17, 0.28) * (0.35 + 0.65 * dayAmount());
        fogAmount = 1.0 - exp(-dist * 0.075 * UNDERWATER_FOG);
    } else if (isEyeInWater == 2) {
        fogTint = vec3(0.60, 0.22, 0.04);
        fogAmount = 1.0 - exp(-dist * 0.6);
    }
#ifdef IS_HAND
    fogAmount = 0.0;
#endif

    // the horror and cinematic looks, as one colour multiplier
    styleTint = vec3(1.0);
#if STYLE == 1
    styleTint = themeTint() * 0.5 + 0.5;
#endif

    gl_Position = gl_ProjectionMatrix * pos;
}

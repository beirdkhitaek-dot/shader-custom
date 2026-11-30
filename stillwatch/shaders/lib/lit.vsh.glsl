#include "/lib/settings.glsl"

#if defined(IS_TERRAIN) || defined(IS_WATER)
attribute vec4 mc_Entity;
#endif
#ifdef IS_TERRAIN
attribute vec2 mc_midTexCoord;
#ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
attribute vec4 at_midBlock;
#endif
uniform float frameTimeCounter;
uniform float rainStrength;
uniform float thunderStrength;
uniform vec3 cameraPosition;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
#endif

#if defined(IS_WATER) && defined(WATER_WAVES)
uniform float frameTimeCounter;
uniform float rainStrength;
uniform float inOcean;
uniform vec3 cameraPosition;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
#endif

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying vec3 viewPos;
varying vec3 normalView;
varying float blockFlag; // 1 = water, 2 = glows by itself
varying float softLight; // 1 = plant, 0.5 = leaves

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
        float sx = sin(t * 1.7 + world.x * 0.8 + world.z * 0.6);
        float sz = cos(t * 1.3 + world.z * 0.8 + world.x * 0.5);
        float weight = 0.5;
        if (id == 10002) weight = (gl_MultiTexCoord0.t < mc_midTexCoord.t) ? 1.0 : 0.0;
        float top = (gl_MultiTexCoord0.t < mc_midTexCoord.t) ? 1.0 : 0.0;
        if (id == 10006) weight = top * 0.5;       // lower half of a tall plant
        if (id == 10007) weight = 0.5 + top * 0.5; // upper half
        // gusts travel across the land; in storms plants also lean downwind
        float gust = 0.7 + 0.6 * sin(t * 0.9 - world.x * 0.11 - world.z * 0.07);
        float storm = rainStrength * (1.0 + thunderStrength);
        vec3 push = vec3(sx, 0.0, sz) * 0.05 * gust * (1.0 + 0.9 * storm)
                  + vec3(0.85, 0.0, 0.53) * 0.030 * storm * gust * (id == 10001 ? 0.3 : 1.0);
        pos.xyz += mat3(gbufferModelView) * (push * WIND * weight);
    }
#endif

#if defined(IS_WATER) && defined(WATER_WAVES)
    if (int(mc_Entity.x + 0.5) == 10003) {
        vec3 w = (gbufferModelViewInverse * pos).xyz + cameraPosition;
        float h = fract(w.y + 0.001);
        if (h > 0.05) {
            float wave = sin(frameTimeCounter * 1.3 + w.x * 0.9 + w.z * 0.4) * 0.6
                       + sin(frameTimeCounter * 1.9 + w.z * 1.3 - w.x * 0.5) * 0.4;
            pos.xyz += mat3(gbufferModelView) * vec3(0.0, (wave - 1.0) * 0.030 * min(WAVE_HEIGHT * (1.0 + 1.5 * rainStrength * inOcean), 3.0), 0.0);
        }
    }
#endif

    blockFlag = 0.0;
#if defined(IS_TERRAIN) || defined(IS_WATER)
    int kind = int(mc_Entity.x + 0.5);
    if (kind == 10003) blockFlag = 1.0;
    if (kind == 10004) blockFlag = 2.0;
    if (kind == 10005) blockFlag = 3.0;
    if (kind == 10008 || kind == 10018) blockFlag = 4.0;
    if (kind == 10009) blockFlag = 5.0;
#if defined(IS_TERRAIN) && defined(IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE)
    // any block that gives strong light, modded ones included, shines
    if (blockFlag < 0.5 && at_midBlock.w > 9.5) blockFlag = 3.0;
#endif
#endif

    normalView = gl_NormalMatrix * gl_Normal;
    softLight = 0.0;
#ifdef IS_TERRAIN
    // Plants are two crossed sheets that face sideways, so the sun barely
    // touches them. Light them like the ground they grow on instead.
    int plant = int(mc_Entity.x + 0.5);
    bool crossed = abs(gl_Normal.y) < 0.1 && abs(abs(gl_Normal.x) - abs(gl_Normal.z)) < 0.1 && abs(gl_Normal.x) > 0.5;
    if (plant == 10001 || plant == 10011) softLight = 0.5;
    if (crossed || plant == 10002 || plant == 10006 || plant == 10007 || (plant >= 10012 && plant <= 10014)) {
        softLight = 1.0;
        normalView = mat3(gbufferModelView) * vec3(0.0, 1.0, 0.0);
    }
#endif
    viewPos = pos.xyz;
    gl_Position = gl_ProjectionMatrix * pos;
}

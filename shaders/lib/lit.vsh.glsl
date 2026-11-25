#include "/lib/settings.glsl"

#if defined(IS_TERRAIN) || defined(IS_WATER)
attribute vec4 mc_Entity;
#endif
#ifdef IS_TERRAIN
attribute vec2 mc_midTexCoord;
uniform float frameTimeCounter;
uniform vec3 cameraPosition;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
#endif

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying vec3 viewPos;
varying vec3 normalView;
varying float waterFlag;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    glcolor  = gl_Color;

    vec4 pos = gl_ModelViewMatrix * gl_Vertex;

#if defined(IS_TERRAIN) && defined(WAVING_PLANTS)
    int id = int(mc_Entity.x + 0.5);
    if (id == 10001 || id == 10002) {
        vec3 world = (gbufferModelViewInverse * pos).xyz + cameraPosition;
        float t = frameTimeCounter;
        float sx = sin(t * 1.7 + world.x * 0.8 + world.z * 0.6);
        float sz = cos(t * 1.3 + world.z * 0.8 + world.x * 0.5);
        float weight = 0.5; // leaves move a little everywhere
        if (id == 10002) {
            // grass and flowers: only the top moves
            weight = (gl_MultiTexCoord0.t < mc_midTexCoord.t) ? 1.0 : 0.0;
        }
        vec3 offset = vec3(sx, 0.0, sz) * 0.05 * WAVE_STRENGTH * weight;
        pos.xyz += mat3(gbufferModelView) * offset;
    }
#endif

    waterFlag = 0.0;
#ifdef IS_WATER
    if (int(mc_Entity.x + 0.5) == 10003) waterFlag = 1.0;
#endif

    normalView = gl_NormalMatrix * gl_Normal;
    viewPos = pos.xyz;
    gl_Position = gl_ProjectionMatrix * pos;
}

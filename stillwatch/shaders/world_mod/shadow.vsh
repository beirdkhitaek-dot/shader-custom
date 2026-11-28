#version 120
#define MOD_DIM
#include "/lib/settings.glsl"
#include "/lib/shadowdistort.glsl"

varying vec2 texcoord;
varying vec4 glcolor;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor  = gl_Color;
#ifdef SHADOWS
    vec4 p = ftransform();
    p.xyz = distortShadow(p.xyz);
    gl_Position = p;
#else
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0); // off screen: shadows are off, draw nothing
#endif
}

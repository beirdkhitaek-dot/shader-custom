#version 120
#include "/lib/settings.glsl"

varying vec4 glcolor;

void main() {
    vec3 c = glcolor.rgb;
    float luma = dot(c, vec3(0.299, 0.587, 0.114));
    c = mix(vec3(luma), c, SKY_COLOR_BOOST);
    gl_FragData[0] = vec4(c, glcolor.a);
}

#version 120
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform float rainStrength;

varying vec4 glcolor;
varying vec3 viewDir;

void main() {
    vec3 c = glcolor.rgb;
    float luma = dot(c, vec3(0.299, 0.587, 0.114));
    c = mix(vec3(luma), c, SKY_COLOR_BOOST);

    // glow around the sun, bigger and redder at sunrise and sunset
    float h = getSunHeight();
    float day = smoothstep(-0.1, 0.2, h) * (1.0 - rainStrength);
    float sd = max(dot(normalize(viewDir), normalize(sunPosition)), 0.0);
    float glow = pow(sd, 6.0) * 0.25 + pow(sd, 48.0) * 0.55;
    glow *= 1.0 + (1.0 - smoothstep(0.0, 0.3, h)) * 0.8;
    c += getSunColor(h) * glow * day;

    gl_FragData[0] = vec4(c, glcolor.a);
}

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

    vec3 vd = normalize(viewDir);
    float h = getSunHeight();
    float clear = 1.0 - rainStrength;
    float day = smoothstep(-0.1, 0.2, h) * clear;
    float sd = max(dot(vd, normalize(sunPosition)), 0.0);
    vec3 sunCol = getSunColor(h);

    // glow around the sun, bigger at sunrise and sunset
    float glow = pow(sd, 6.0) * 0.28 + pow(sd, 48.0) * 0.6;
    float low = 1.0 - smoothstep(0.0, 0.3, h);
    glow *= 1.0 + low * 0.8;
    c += sunCol * glow * day;

    // colored horizon band at sunrise and sunset, strongest toward the sun
    float up = dot(vd, normalize(upPosition));
    float hor = pow(1.0 - clamp(up, 0.0, 1.0), 3.0);
    float sunsetAmt = low * smoothstep(-0.15, 0.02, h) * clear;
    c = mix(c, sunCol * 1.05, hor * sunsetAmt * (0.3 + 0.7 * sd));

    gl_FragData[0] = vec4(c, glcolor.a);
}

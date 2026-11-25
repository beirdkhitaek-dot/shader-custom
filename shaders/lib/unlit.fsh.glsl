#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D texture;

varying vec2 texcoord;
varying vec4 glcolor;

void main() {
    vec4 c = texture2D(texture, texcoord) * glcolor;
#ifdef IS_CLOUDS
    // clouds turn orange at sunrise and sunset
    float h = getSunHeight();
    float sunsetAmt = (1.0 - smoothstep(0.0, 0.3, h)) * smoothstep(-0.15, 0.02, h);
    c.rgb *= mix(vec3(1.0), getSunColor(h) * 1.15, sunsetAmt * 0.7);
#endif
    gl_FragData[0] = c;
}

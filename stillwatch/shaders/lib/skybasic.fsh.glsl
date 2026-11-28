// the game's own sky (only seen when the pack sky is chosen or in modded dimensions)
uniform vec3 skyColor;
uniform vec3 fogColor;
uniform vec3 upPosition;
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
    float up = max(dot(normalize(v.xyz / v.w), normalize(upPosition)), 0.0);
    gl_FragData[0] = vec4(mix(skyColor, fogColor, 0.25 / (up * up + 0.25)), 1.0);
}

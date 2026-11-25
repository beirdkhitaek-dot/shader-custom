#include "/lib/shadowdistort.glsl"

uniform vec3 sunPosition;
uniform vec3 upPosition;

// how high the sun is: 1 = straight up, 0 = horizon, below 0 = night
float getSunHeight() {
    return dot(normalize(sunPosition), normalize(upPosition));
}

vec3 getSunColor(float h) {
#if SUN_STYLE == 0
    vec3 dayCol = vec3(1.00, 0.86, 0.66);
#elif SUN_STYLE == 1
    vec3 dayCol = vec3(1.00, 0.97, 0.92);
#else
    vec3 dayCol = vec3(0.88, 0.94, 1.00);
#endif
    vec3 sunsetCol = vec3(1.00, 0.55, 0.28);
    vec3 moonCol   = vec3(0.25, 0.32, 0.50);
    vec3 col = mix(sunsetCol, dayCol, smoothstep(0.0, 0.35, h));
    return mix(moonCol, col, smoothstep(-0.08, 0.08, h));
}

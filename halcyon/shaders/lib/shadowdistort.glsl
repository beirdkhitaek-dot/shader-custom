// squeezes the shadow map so the area near the player gets more detail
vec3 distortShadow(vec3 p) {
    float f = length(p.xy) * 0.85 + 0.15;
    return vec3(p.xy / f, p.z);
}

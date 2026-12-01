// Block, mob and water lighting. Fog is added later in composite.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#ifdef IS_WATER
#include "/lib/sky.glsl"
uniform vec3 cameraPosition;
uniform vec3 fogColor;
uniform int isEyeInWater;
#if defined(WATER_DEPTH) || defined(WATER_REFLECT)
uniform sampler2D depthtex1;
uniform mat4 gbufferProjectionInverse;
uniform float viewWidth;
uniform float viewHeight;
#endif
#ifdef WATER_REFLECT
uniform sampler2D colortex4; // the world without water, saved by deferred
uniform mat4 gbufferProjection;
uniform mat4 gbufferModelView;
#endif
#endif

uniform sampler2D texture;
#ifndef IS_WATER
uniform vec3 cameraPosition;
#endif
#if defined(SHADOWS) && !defined(NETHER) && !defined(END)
#define USE_SHADOWS
#endif
#ifdef USE_SHADOWS
uniform sampler2D shadowtex1;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
#include "/lib/shadowdistort.glsl"
#endif
uniform vec3 shadowLightPosition;
uniform vec4 entityColor;
#ifdef IS_ENTITY
uniform int entityId;
#endif
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
uniform int heldItemId;
uniform int heldItemId2;
uniform float nightVision;

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying vec3 viewPos;
varying vec3 normalView;
varying float blockFlag;
varying float softLight;

#ifdef USE_SHADOWS
float shadowLookup(vec3 sc, float bias) {
    float texel = 1.0 / float(shadowMapResolution);
    float z = sc.z - bias;
#if SHADOW_SOFTNESS == 0
    return step(z, texture2D(shadowtex1, sc.xy).r);
#elif SHADOW_SOFTNESS == 2
    float sum = 0.0;
    for (int i = 0; i < 8; i++) {
        float ang = float(i) * 2.39996;
        vec2 o = vec2(cos(ang), sin(ang)) * sqrt((float(i) + 0.5) / 8.0) * 2.4 * texel;
        sum += step(z, texture2D(shadowtex1, sc.xy + o).r);
    }
    return sum / 8.0;
#else
    float r = (SHADOW_SOFTNESS == 1 ? 0.6 : 1.4) * texel;
    return 0.25 * (step(z, texture2D(shadowtex1, sc.xy + vec2( r,  r)).r)
                 + step(z, texture2D(shadowtex1, sc.xy + vec2(-r,  r)).r)
                 + step(z, texture2D(shadowtex1, sc.xy + vec2( r, -r)).r)
                 + step(z, texture2D(shadowtex1, sc.xy + vec2(-r, -r)).r));
#endif
}
#endif

#if defined(IS_WATER) && defined(WATER_REFLECT)
// follow the mirrored view ray across the screen until it goes behind something
vec4 screenReflection(vec3 from, vec3 ray) {
    vec3 p = from;
    float stride = 0.6;
    for (int i = 0; i < 16; i++) {
        p += ray * stride;
        vec4 c = gbufferProjection * vec4(p, 1.0);
        if (c.w <= 0.0) break;
        vec2 uv = c.xy / c.w * 0.5 + 0.5;
        if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) break;
        float d = texture2D(depthtex1, uv).r;
        if (d < 1.0 && d > 0.56) {
            vec4 s = gbufferProjectionInverse * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
            float behind = s.z / s.w - p.z;
            if (behind > 0.0 && behind < stride * 1.6 + 0.8) {
                // step back and forth to land on the surface itself
                vec3 lo = p - ray * stride;
                vec3 hi = p;
                for (int j = 0; j < 4; j++) {
                    vec3 mid = (lo + hi) * 0.5;
                    vec4 m = gbufferProjection * vec4(mid, 1.0);
                    vec2 at = m.xy / m.w * 0.5 + 0.5;
                    vec4 z = gbufferProjectionInverse * vec4(vec3(at, texture2D(depthtex1, at).r) * 2.0 - 1.0, 1.0);
                    if (z.z / z.w > mid.z) { hi = mid; uv = at; } else lo = mid;
                }
                float edge = min(min(uv.x, 1.0 - uv.x), 1.0 - uv.y);
                return vec4(texture2D(colortex4, uv).rgb, smoothstep(0.0, 0.10, edge));
            }
        }
        stride *= 1.28;
    }
    return vec4(0.0);
}
#endif

/* DRAWBUFFERS:0 */
void main() {
    vec4 albedo = texture2D(texture, texcoord) * glcolor;
#ifdef CUTOUT
    if (albedo.a < 0.1) discard;
#endif
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);
#ifdef PARTICLES
    // rain splashes are pure blue and stick out like squares in dim places
    if (rainStrength > 0.01 && length(viewPos) > 2.5 && albedo.b > 1.5 * albedo.g && albedo.b > 2.0 * albedo.r) {
        albedo.rgb = mix(albedo.rgb, luma(albedo.rgb) * vec3(1.10, 1.25, 1.45), 0.85 * rainStrength);
        albedo.a *= 1.0 - 0.45 * rainStrength;
    }
#endif

#ifdef PARTICLES
    // particles come with no facing at all (the leftover one points south,
    // where the sun never shines), so light them from above
    vec3 N = normalize(upPosition);
#else
    vec3 N = length(normalView) > 0.1 ? normalize(normalView) : normalize(upPosition);
#endif
    vec3 Nw = mat3(gbufferModelViewInverse) * N;
    vec3 L = normalize(shadowLightPosition);
    float day = dayAmount();
    float blood = bloodAmount();
    float ndl = max(dot(N, L), 0.0);
    // light shines through leaves, so their far sides are not black
    if (softLight > 0.25 && softLight < 0.75) ndl = max(ndl, 0.45 * smoothstep(0.0, 0.2, abs(sunHeight())));
#ifdef PARTICLES
    // a puff of smoke or dust catches the sun from any height
    ndl = max(ndl, 0.70 * smoothstep(0.0, 0.2, abs(sunHeight())));
#endif
    float sky = clamp((lmcoord.y - 0.03) * 1.07, 0.0, 1.0);
    float block = clamp((lmcoord.x - 0.03) * 1.07, 0.0, 1.0);
    float skyAccess = smoothstep(0.75, 0.95, lmcoord.y);

    float shadow = 1.0;
#ifdef USE_SHADOWS
    if (ndl > 0.0 && skyAccess > 0.0) {
        vec3 wp = (gbufferModelViewInverse * vec4(viewPos + N * 0.10, 1.0)).xyz;
        float dxz = length(wp.xz);
        if (dxz < shadowDistance) {
            vec3 sp = (shadowProjection * (shadowModelView * vec4(wp, 1.0))).xyz;
            sp = distortShadow(sp) * 0.5 + 0.5;
            if (sp.x > 0.0 && sp.x < 1.0 && sp.y > 0.0 && sp.y < 1.0 && sp.z < 1.0) {
                float lit = shadowLookup(sp, 0.0009 + 0.0014 * (1.0 - ndl) + 0.0012 * softLight);
                shadow = mix(lit, 1.0, smoothstep(0.7, 1.0, dxz / shadowDistance));
            }
        }
    }
#endif

    // ---- light ----
#ifdef NETHER
    vec3 light = vec3(0.60, 0.37, 0.29) * (0.80 + 0.20 * Nw.y);
#elif defined(END)
    vec3 light = vec3(0.32, 0.26, 0.45) * (0.80 + 0.20 * Nw.y);
#else
    // Night Visibility: faint cold minimum so the ground always keeps its shape
    float floorAmt = (0.045 + 0.070 * float(NIGHT_VISION)) * mix(1.30, 1.0, sky);
    // your eyes adjust to what is close by
    floorAmt += 0.040 * float(NIGHT_VISION) * clamp(1.0 - length(viewPos) / 16.0, 0.0, 1.0);
#if STYLE != 1
    floorAmt = floorAmt * 1.6 + 0.05;
#else
    floorAmt = floorAmt * 1.7 + 0.03;
#endif
    floorAmt *= 1.0 - 0.75 * sky * day;
    vec3 light = vec3(0.80, 0.92, 1.10) * floorAmt * (0.82 + 0.18 * Nw.y);

#if STYLE == 1
    vec3 skyAmb = mix(vec3(0.075, 0.105, 0.185), vec3(0.39, 0.46, 0.58), day);
    skyAmb = mix(skyAmb, vec3(0.19, 0.045, 0.040), blood);
    vec3 sunCol = mix(vec3(0.90, 0.86, 0.72), vec3(1.00, 0.46, 0.20), duskAmount()) * 0.70;
    vec3 moonCol = mix(vec3(0.17, 0.23, 0.39), vec3(0.35, 0.06, 0.035), blood);
#else
    vec3 skyAmb = mix(vec3(0.130, 0.175, 0.300), vec3(0.56, 0.63, 0.76), day);
    skyAmb = mix(skyAmb, vec3(0.52, 0.45, 0.52), duskAmount() * 0.6);
    vec3 sunCol = mix(vec3(1.00, 0.91, 0.74), vec3(1.00, 0.52, 0.22), duskAmount()) * 0.62;
    vec3 moonCol = vec3(0.16, 0.23, 0.40);
#endif
    // a full moon lights the night more than a new one
    moonCol *= 0.55 + 0.45 * abs(float(moonPhase) - 4.0) / 4.0;
    // snow and sand bounce more light around
    skyAmb *= 1.0 + (0.08 * IN_SNOW + 0.05 * IN_DRY) * day;
    light += skyAmb * sky * sky * (0.72 + 0.28 * Nw.y) * (1.0 - 0.22 * rainStrength);

    vec3 direct = mix(moonCol, sunCol * SUN_STRENGTH, day) * smoothstep(0.0, 0.12, abs(sunHeight()));
#if defined(CLOUD_SHADOWS) && defined(CLOUDS) && !defined(IS_WATER)
    // patches of shade drift over open land
    if (skyAccess > 0.0 && day > 0.0) {
        vec3 at = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz + cameraPosition;
        float wind = 1.0 + 3.0 * (blizzardAmount() + sandAmount() + seaStormAmount());
        vec2 spot = at.xz * 0.022 + vec2(frameTimeCounter * 0.030, frameTimeCounter * 0.012) * wind;
        float thick = noise(spot) * 0.7 + noise(spot * 2.6 + 4.0) * 0.3;
        float cloudy = smoothstep(0.52, 0.70, thick + (CLOUD_AMOUNT - 1.0) * 0.18) * clamp(CLOUD_AMOUNT * 2.0, 0.0, 1.0);
        direct *= 1.0 - 0.55 * cloudy * day;
    }
#endif
    light += direct * ndl * shadow * skyAccess * (1.0 - 0.85 * rainStrength);
    // soft sky light on the sides the sun misses, so they never go black
    vec3 fill = mix(vec3(0.235, 0.265, 0.325), vec3(0.280, 0.200, 0.185), duskAmount());
    light += fill * (STYLE == 1 ? 0.45 : 1.0) * SHADE_LIGHT * day * sky * (1.0 - ndl * shadow)
           * (1.0 - 0.45 * rainStrength) * (0.86 + 0.14 * abs(Nw.z) + 0.10 * Nw.y);
    // daylight spilling into rooms and under trees
    light += vec3(0.10, 0.09, 0.075) * day * sky * (1.0 - skyAccess);
    light *= themeTint() * 0.5 + 0.5;
#endif

#if defined(BOUNCE_LIGHT) && !defined(NETHER) && !defined(END)
    // sunlight bouncing off the ground warms walls and undersides
    light += vec3(0.11, 0.085, 0.055) * (0.5 - 0.5 * Nw.y) * day * skyAccess * (1.0 - rainStrength);
    // a thin cold edge of moonlight
    float rim = 1.0 - max(dot(N, -normalize(viewPos)), 0.0);
#ifdef PARTICLES
    rim = 0.0;
#endif
    light += vec3(0.05, 0.075, 0.13) * rim * rim * rim * (1.0 - day) * skyAccess * (1.0 - rainStrength);
#endif

    // warm torch light with a living flame
    float flame = 1.0;
#ifdef FLICKER
    flame += 0.055 * sin(frameTimeCounter * 7.3) + 0.035 * sin(frameTimeCounter * 17.0 + 2.0);
#endif
    float b = block * block * flame;
    vec3 torchCol = mix(vec3(0.92, 0.90, 0.88), vec3(1.15, 0.66, 0.28), TORCH_WARMTH);
#ifdef CHRISTMAS
    // cosy lamps against a cold outdoors
    torchCol = vec3(1.28, 0.66, 0.22);
    light *= mix(vec3(1.0), vec3(0.92, 0.98, 1.10), sky);
#endif
    vec3 torch = torchCol * TORCH_STRENGTH * b * (0.55 + 0.75 * block) * (1.0 - 0.88 * sky * day);

#ifdef HAND_LIGHT
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    if (held > 0.0) {
        float reach = clamp(1.0 - length(viewPos) / (held * 1.25), 0.0, 1.0);
        float facing = 0.55 + 0.45 * max(dot(N, -normalize(viewPos)), 0.0);
#ifdef PARTICLES
        facing = 1.0;
#endif
        vec3 handLight = mix(vec3(1.05), vec3(1.30, 0.84, 0.44), TORCH_WARMTH) * TORCH_STRENGTH * reach * sqrt(reach) * facing * (held / 15.0) * flame;
        // some held lights have their own colour (see item.properties)
        int held0 = heldBlockLightValue2 > heldBlockLightValue ? heldItemId2 : heldItemId;
        vec3 hue = vec3(0.0);
        if (held0 == 20001) hue = vec3(0.35, 0.90, 1.15);
        else if (held0 == 20002) hue = vec3(1.30, 0.22, 0.14);
        else if (held0 == 20003) hue = vec3(0.70, 1.00, 1.15);
        else if (held0 == 20004) hue = vec3(0.85, 0.40, 1.25);
        else if (held0 == 20005) hue = vec3(0.45, 1.15, 0.45);
        if (hue.r + hue.g > 0.0) handLight = hue * 1.35 * TORCH_STRENGTH * reach * facing * (held / 15.0) * flame;
        torch = max(torch, handLight * (1.0 - 0.8 * sky * day));
    }
#endif
    light += torch;
    light = mix(light, max(light, vec3(0.85)), nightVision);
    if (blockFlag > 1.5 && blockFlag < 2.5) light = max(light, vec3(1.05)); // soul fire, portals and the like keep their colour

#ifdef IS_WATER
    float glint = 0.0;
    if (blockFlag > 0.5 && blockFlag < 1.5 && abs(Nw.y) > 0.5) {
        vec3 rel = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz;
        vec3 eye = -normalize(rel);
        if (isEyeInWater == 1 && rel.y > 0.0) {
            // seen from underneath: a thin, murky ceiling
            gl_FragData[0] = vec4(albedo.rgb * vec3(0.20, 0.42, 0.45) * max(light, vec3(0.25)), 0.55);
            return;
        }
        vec2 q = rel.xz + cameraPosition.xz;
        float t = frameTimeCounter;
        vec2 slope = vec2(0.8, 0.6) * cos(dot(q, vec2(0.8, 0.6)) * 1.2 + t * 1.2) * 0.045
                   + vec2(-0.5, 0.86) * cos(dot(q, vec2(-0.5, 0.86)) * 2.3 + t * 1.7) * 0.030
                   + vec2(0.96, -0.28) * cos(dot(q, vec2(0.96, -0.28)) * 4.1 + t * 2.4) * 0.018
                   + vec2(0.17, 0.98) * cos(dot(q, vec2(0.17, 0.98)) * 7.3 + t * 3.1) * 0.012;
        // small chop breaks reflections into shimmering streaks
        float away = length(rel.xz);
#ifdef FULL_REFLECTIONS
        slope += (vec2(noise(q * 1.9 + vec2(t * 0.7, t * 0.4)), noise(q * 2.4 - vec2(t * 0.5, t * 0.8))) - 0.5) * 0.085;
#endif
        // rough seas in ocean storms, flat in swamps
        slope *= WAVE_HEIGHT * (1.0 + 1.6 * clamp(seaStormAmount(), 0.0, 1.0) + 0.25 * IN_OCEAN) * (1.0 - 0.55 * IN_SWAMP);
        // calmer far away, so distant reflections don't sparkle
        slope *= mix(1.0, 0.35, smoothstep(12.0, 70.0, away));
#ifndef WATER_WAVES
        slope = vec2(0.0);
#endif
#ifdef RAIN_RIPPLES
        float rain = rainStrength * (1.0 - IN_SNOW) * (1.0 - IN_DRY) * skyAccess;
        if (rain > 0.01 && away < 24.0) {
            vec2 g = q * 1.4;
            vec2 cell = floor(g);
            vec2 d = fract(g) - (vec2(hash(cell), hash(cell + 5.0)) * 0.4 + 0.3);
            float age = fract(t * 1.1 + hash(cell + 9.0));
            float dl = length(d);
            float ring = sin((dl - age * 0.30) * 60.0) * smoothstep(0.07, 0.0, abs(dl - age * 0.30)) * (1.0 - age);
            slope += d / max(dl, 0.001) * ring * 0.22 * rain;
        }
#endif
        vec3 wn = normalize(vec3(-slope.x, 1.0, -slope.y));
        float fres = 0.04 + 0.96 * pow(1.0 - clamp(dot(eye, wn), 0.0, 1.0), 4.0);
        vec3 r = reflect(-eye, wn);
        r.y = abs(r.y);
#if SKY_SOURCE == 1 || defined(MOD_DIM)
        vec3 refl = fogColor * 0.85;
#elif defined(FULL_REFLECTIONS)
        vec3 refl = worldSky(r, fogColor, true);
#else
        vec3 refl = worldSky(r, fogColor, false);
#endif
        float mirrored = 0.0;
#ifdef WATER_REFLECT
        if (isEyeInWater == 0) {
            vec4 found = screenReflection(viewPos, normalize(mat3(gbufferModelView) * r));
            refl = mix(refl, found.rgb, found.a);
            mirrored = found.a;
        }
#endif
        vec3 sunD = sunDirWorld();
        vec3 lightD = sunHeight() > 0.0 ? sunD : -sunD;
        glint = pow(max(dot(r, lightD), 0.0), 160.0) * shadow * skyAccess * (1.0 - rainStrength);

        // the water's own colour comes from the biome (turquoise seas, green swamps)
        vec3 tint = max(mix(vec3(luma(glcolor.rgb)), glcolor.rgb, 0.95), 0.0);
        float thickness = 3.0;
#ifdef WATER_DEPTH
        vec2 at = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
        vec4 floorPos = gbufferProjectionInverse * vec4(vec3(at, texture2D(depthtex1, at).r) * 2.0 - 1.0, 1.0);
        thickness = max(length(floorPos.xyz / floorPos.w) - length(viewPos), 0.0);
#endif
        float murk = 1.0 - exp(-thickness * 0.14 / WATER_CLARITY);
#if STYLE == 1
        vec3 shallow = tint * vec3(0.30, 0.50, 0.50);
        vec3 deepCol = tint * vec3(0.10, 0.22, 0.24);
#else
        vec3 shallow = tint * vec3(0.55, 0.85, 0.80) + vec3(0.02, 0.10, 0.07);
        vec3 deepCol = tint * vec3(0.24, 0.40, 0.48) + vec3(0.0, 0.02, 0.03);
#endif
        shallow = mix(shallow, vec3(0.08, 0.50, 0.48), inWarmSea * 0.45);
        deepCol = mix(deepCol, vec3(0.02, 0.22, 0.34), inWarmSea * 0.45);
        shallow = mix(shallow, vec3(0.16, 0.27, 0.31), inColdSea * 0.65);
        deepCol = mix(deepCol, vec3(0.045, 0.105, 0.165), inColdSea * 0.65);
        // swamps are muddy, storms turn the sea grey
        shallow = mix(shallow, vec3(0.20, 0.24, 0.12), IN_SWAMP * 0.6);
        deepCol = mix(deepCol, vec3(0.09, 0.12, 0.06), IN_SWAMP * 0.6);
        deepCol = mix(deepCol, vec3(0.07, 0.11, 0.14), rainStrength * 0.6);
        vec3 body = mix(shallow, deepCol, murk) * max(light, vec3(0.08));
        float k = clamp(fres + 0.04 + 0.10 * mirrored, 0.0, 1.0) * max(sky, mirrored);
        vec3 col = mix(body, refl, k) + mix(vec3(0.27, 0.33, 0.45), vec3(1.00, 0.90, 0.70), day) * glint;
        // foam on wave crests during sea storms
        float foam = 0.0;
        if (seaStormAmount() > 0.01) {
            float patch0 = smoothstep(0.58, 0.85, noise(q * vec2(0.22, 0.5) + vec2(t * 0.3, t * 0.2)));
            float grain0 = smoothstep(0.45, 0.80, noise(q * 2.7 - vec2(t * 0.6, 0.0)));
            foam = patch0 * grain0 * clamp(seaStormAmount(), 0.0, 1.0) * (1.0 - smoothstep(24.0, 72.0, length(viewPos)));
        }
        col = mix(col, vec3(0.75, 0.80, 0.84) * max(light, vec3(0.1)), foam * 0.7);
        float alpha = clamp(mix(0.28, 0.86, murk) / WATER_CLARITY + 0.55 * fres + glint + foam + 0.30 * mirrored * fres, 0.18, 1.0);
#ifdef WATER_DEPTH
        float edge = (1.0 - smoothstep(0.0, 0.35, thickness)) * (0.5 + 0.5 * sin(thickness * 30.0 - t * 2.0));
        col += vec3(0.20, 0.24, 0.26) * edge * light;
        alpha = clamp(alpha + edge * 0.2, 0.0, 1.0);
#endif
        gl_FragData[0] = vec4(col, alpha);
        return;
    }
#endif

#if defined(WET_GROUND) && !defined(NETHER) && !defined(END) && !defined(IS_WATER) && !defined(PARTICLES) && !defined(IS_HAND)
    float wet = wetness * (1.0 - IN_SNOW) * (1.0 - IN_DRY) * skyAccess * smoothstep(0.5, 0.9, Nw.y) * (1.0 - step(0.9, softLight));
    albedo.rgb *= 1.0 - 0.25 * wet;
#endif
#if !defined(NETHER) && !defined(END) && !defined(IS_WATER) && !defined(PARTICLES) && !defined(IS_HAND)
    // snow settles on open ground during a blizzard
    float frost = clamp(blizzardAmount(), 0.0, 1.0) * skyAccess * smoothstep(0.6, 0.95, Nw.y);
    albedo.rgb = mix(albedo.rgb, vec3(0.88, 0.91, 0.96), frost * 0.35);
#endif
#if defined(CHRISTMAS) && !defined(NETHER) && !defined(END) && !defined(IS_WATER) && !defined(IS_ENTITY) && !defined(PARTICLES) && !defined(IS_HAND)
    // a light dusting of frost on whatever faces the open sky
    float dust = skyAccess * smoothstep(0.6, 0.95, Nw.y) * (softLight > 0.75 ? 0.35 : 1.0);
    if (dust > 0.0) {
        vec2 spot = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xz + cameraPosition.xz;
        albedo.rgb = mix(albedo.rgb, vec3(0.86, 0.90, 0.97), dust * (0.22 + 0.30 * noise(floor(spot * 8.0) * 0.23)));
    }
#endif
    vec3 lit = albedo.rgb * light;
#if !defined(NETHER) && !defined(END)
    float dim = (1.0 - day) * (1.0 - smoothstep(0.1, 0.7, lmcoord.x));
    lit = mix(lit, luma(lit) * vec3(0.82, 0.96, 1.28), dim * 0.45);
#endif
    vec3 over = max(lit - 0.72, 0.0);
    lit = min(lit, vec3(0.72)) + 0.28 * (1.0 - exp(-over / 0.28));
    float bright = max(albedo.r, max(albedo.g, albedo.b));
    float chroma = bright - min(albedo.r, min(albedo.g, albedo.b));
    // lava and lamps: their bright parts shine
    if (blockFlag > 2.5 && blockFlag < 3.5) lit = max(lit, albedo.rgb * smoothstep(0.45, 0.85, bright) * 1.10 * flame);
#ifdef GLOWING_ORES
    // only the coloured specks of an ore, and faintly
    if (blockFlag > 3.5 && blockFlag < 4.5) lit = max(lit, albedo.rgb * smoothstep(0.22, 0.45, chroma) * 0.45);
#endif
#if defined(WET_GROUND) && !defined(NETHER) && !defined(END) && !defined(IS_WATER) && !defined(PARTICLES) && !defined(IS_HAND)
    if (wet > 0.01) {
        // sky shine on wet surfaces, strongest at a low viewing angle
        float graze = 1.0 - max(dot(N, -normalize(viewPos)), 0.0);
        float puddle = smoothstep(0.35, 0.70, noise(((gbufferModelViewInverse * vec4(viewPos, 1.0)).xz + cameraPosition.xz) * 0.35));
        vec3 shine = skyBase(vec3(0.0, 0.3, 1.0)) * 1.15 + vec3(0.02, 0.03, 0.045);
        lit = mix(lit, shine, wet * (0.04 + 0.55 * graze * graze * graze) * (0.45 + 0.75 * puddle));
        lit += torch * graze * wet * 0.12 * puddle;
    }
#endif
#if !defined(NETHER) && !defined(END)
    float sunUp = smoothstep(0.0, 0.12, abs(sunHeight())) * (1.0 - rainStrength);
#ifdef SHINY_BLOCKS
    // metal, ice, polished stone: sun glints and a sheen of sky
    if (blockFlag > 4.5) {
        vec3 view = -normalize(viewPos);
        // the brighter specks of the texture shine most
        float gloss = 0.30 + 0.70 * smoothstep(0.15, 0.75, luma(albedo.rgb));
        float spec = pow(max(dot(N, normalize(L + view)), 0.0), 40.0) * shadow * skyAccess * sunUp;
        float graze = 1.0 - max(dot(N, view), 0.0);
        graze *= graze * graze;
        vec3 mirror = reflect(mat3(gbufferModelViewInverse) * -view, Nw);
        lit += mix(vec3(0.20, 0.28, 0.45), vec3(1.00, 0.88, 0.64), day) * spec * 0.42 * gloss;
        lit = mix(lit, skyBase(mirror), graze * 0.35 * sky * sky * gloss);
        lit += torch * pow(max(dot(N, view), 0.0), 24.0) * 0.16 * gloss;
    }
#endif
#ifdef LEAF_GLOW
    // looking toward the sun, it shines through leaves and grass
    if (softLight > 0.25) {
        float through = max(dot(normalize(viewPos), L), 0.0);
        through *= through * through * through;
        lit += albedo.rgb * mix(vec3(0.70, 0.55, 0.20), vec3(0.95, 0.45, 0.12), duskAmount())
             * through * day * shadow * skyAccess * sunUp * 0.75;
    }
#endif
#endif
#ifdef IS_ENTITY
    vec4 eyeLayer = vec4(0.0);
#endif
#if defined(IS_ENTITY) && defined(MOB_EYES)
    // a bright spot surrounded by dark skin is treated as an eye (or teeth)
    vec3 skin = texture2D(texture, texcoord).rgb * glcolor.rgb;
    float spot = max(skin.r, max(skin.g, skin.b));
    if (spot > 0.40 && entityId != 1) {
        const float o = 2.0 / 64.0;
        float around = 0.0;
        vec4 a = texture2D(texture, texcoord + vec2(o, 0.0));  around += mix(1.0, luma(a.rgb), step(0.5, a.a));
        a = texture2D(texture, texcoord - vec2(o, 0.0));       around += mix(1.0, luma(a.rgb), step(0.5, a.a));
        a = texture2D(texture, texcoord + vec2(0.0, o));       around += mix(1.0, luma(a.rgb), step(0.5, a.a));
        a = texture2D(texture, texcoord - vec2(0.0, o));       around += mix(1.0, luma(a.rgb), step(0.5, a.a));
        float eye = (1.0 - smoothstep(0.10, 0.20, around * 0.25)) * smoothstep(0.40, 0.60, spot);
        // stronger in the dark
        eye *= 1.0 - 0.7 * sky * day;
#if EYE_COLOR == 1
        vec3 eyeCol = vec3(1.0, 0.06, 0.03);
#elif EYE_COLOR == 2
        vec3 eyeCol = vec3(0.92, 0.96, 1.0);
#else
        vec3 eyeCol = min(albedo.rgb * 1.45, vec3(1.0));
#endif
        eyeCol *= 0.55 + 0.225 * float(EYE_STRENGTH);
        lit = mix(lit, eyeCol, eye);
        eyeLayer = vec4(eyeCol * eye, eye);
    }
#endif
#ifdef IS_ENTITY
    gl_FragData[1] = eyeLayer;
#endif
    gl_FragData[0] = vec4(lit, albedo.a);

}

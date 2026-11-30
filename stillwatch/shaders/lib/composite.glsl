// Fog, biome weather, light shafts, lightning and the eye's brightness sensor
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform sampler2D colortex5;
#if defined(MOB_EYES) && defined(EYE_FOG)
uniform sampler2D colortex2;
#endif
uniform mat4 gbufferProjectionInverse;
uniform vec3 cameraPosition;
uniform vec3 fogColor;
uniform float far;
uniform float frameTime;
uniform float viewWidth;
uniform float viewHeight;
uniform int isEyeInWater;
uniform float blindness;
uniform float darknessFactor;
#if !defined(NETHER) && !defined(END)
#if SHAFTS == 2 && defined(SHADOWS)
#define USE_SHAFTS
#elif SHAFTS > 0
#define LIGHT_BEAMS
#endif
#endif
#ifdef LIGHT_BEAMS
uniform mat4 gbufferProjection;
#endif
#ifdef USE_SHAFTS
uniform sampler2D shadowtex1;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
#include "/lib/shadowdistort.glsl"
#endif

#ifdef AUTO_BRIGHTNESS
const bool colortex0MipmapEnabled = true;
#endif
// colortex5 remembers the brightness from the last frame
const bool colortex5Clear = false;
// how fast the world gets wet and dries again (tenths of a second); the rainbow follows this
const float wetnessHalflife = 200.0;
const float drynessHalflife = 600.0;

varying vec2 texcoord;

// 16 bits of brightness spread over two 8-bit channels
vec2 packValue(float v) {
    float x = clamp(v / 4.0, 0.0, 0.999) * 255.0;
    return vec2(floor(x) / 255.0, fract(x));
}
float unpackValue(vec2 p) { return (p.x + p.y / 255.0) * 4.0; }

/* DRAWBUFFERS:05 */
void main() {
    float depth = texture2D(depthtex0, texcoord).r;
    vec4 v = gbufferProjectionInverse * vec4(vec3(texcoord, depth) * 2.0 - 1.0, 1.0);
    vec3 rel = (gbufferModelViewInverse * vec4(v.xyz / v.w, 1.0)).xyz;
    float dist = length(rel);
    vec3 dir = rel / dist;
    bool isSky = depth >= 1.0;
    vec2 seenAt = texcoord;
#ifdef HEAT_HAZE
    // hot air shimmers: all of the Nether, and far desert ground at noon
#if defined(NETHER)
    float heat = 1.0;
#elif defined(END)
    float heat = 0.0;
#else
    float heat = IN_DRY * dayAmount() * (1.0 - rainStrength) * outdoorAmount();
#endif
    if (heat > 0.02 && isEyeInWater == 0 && depth > 0.56) {
        vec2 q = vec2(texcoord.x * 34.0, texcoord.y * 55.0 - frameTimeCounter * 2.6);
        seenAt += (vec2(noise(q), noise(q + 13.0)) - 0.5) * 0.0045 * heat * smoothstep(10.0, 40.0, dist);
    }
#endif
    vec3 col = texture2D(colortex0, seenAt).rgb;
    vec3 mist = airColor(dir, fogColor);
    float day = dayAmount();
    float outside = outdoorAmount();

#if SSAO > 0 && !defined(NETHER) && !defined(END)
    // ambient occlusion from depth alone. Each pair of samples sits on opposite
    // sides: on flat ground they average out, in a corner they come out nearer.
    float waterDepth = texture2D(depthtex1, texcoord).r;
    if (!isSky && depth > 0.56 && waterDepth - depth < 0.00002 && dist < 64.0) {
        float zw = gbufferProjectionInverse[2][3];
        float ww = gbufferProjectionInverse[3][3];
        float z = 1.0 / (zw * (depth * 2.0 - 1.0) + ww);
        float spread = clamp(0.30 / z, 0.004, 0.05); // about the same size in blocks
        float turn = 6.2831 * fract(52.98 * fract(dot(gl_FragCoord.xy, vec2(0.0671, 0.0058))));
        float occ = 0.0;
        const int pairs = SSAO == 2 ? 4 : 2;
        for (int i = 0; i < pairs; i++) {
            float a = turn + 3.14159 * float(i) / float(pairs);
            vec2 o = vec2(cos(a), sin(a) * viewWidth / viewHeight) * spread * (mod(float(i), 2.0) < 0.5 ? 1.0 : 0.55);
            float za = 1.0 / (zw * (texture2D(depthtex0, texcoord + o).r * 2.0 - 1.0) + ww);
            float zb = 1.0 / (zw * (texture2D(depthtex0, texcoord - o).r * 2.0 - 1.0) + ww);
            float dip = z - 2.0 * za * zb / (za + zb);
            // far apart in depth means two separate things, not a corner
            occ += smoothstep(0.02, 0.30, dip) * (1.0 - smoothstep(0.7, 1.5, abs(z - min(za, zb))));
        }
        col *= 1.0 - 0.42 * occ / float(pairs) * (1.0 - smoothstep(32.0, 64.0, dist)) * (1.0 - 0.6 * smoothstep(0.55, 0.9, luma(col)));
    }
#endif

    if (isEyeInWater == 1) {
#if defined(CAUSTICS) && !defined(NETHER) && !defined(END)
        if (!isSky && dist < 32.0) {
            vec3 w = rel + cameraPosition;
            vec2 q = w.xz * 0.75 + w.y * 0.25;
            float t = frameTimeCounter * 0.35;
            float a = noise(q + vec2(t, t * 0.6));
            float b = noise(q * 1.3 - vec2(t * 0.8, t));
            col *= 1.0 + pow(1.0 - abs(a - b), 8.0) * 0.55 * day * outside * (1.0 - dist / 32.0);
        }
#endif
        // fogColor under water is the biome's own water fog colour
#if STYLE == 1
        vec3 deepCol = fogColor * 0.45 + vec3(0.0, 0.015, 0.02);
        float thickness = 0.09;
#else
        vec3 deepCol = fogColor * 0.75 + vec3(0.0, 0.035, 0.07);
        float thickness = 0.045;
#endif
        deepCol *= 0.15 + 0.85 * day;
        col *= vec3(0.68, 0.90, 0.98);
        col = mix(col, deepCol, isSky ? 1.0 : 1.0 - exp(-dist * thickness * UNDERWATER_FOG / WATER_CLARITY));
    } else if (isEyeInWater == 2) {
        col = mix(col, vec3(0.40, 0.09, 0.01), isSky ? 1.0 : 1.0 - exp(-dist * 0.9));
    } else if (isEyeInWater == 3) {
        col = mix(col, vec3(0.62, 0.68, 0.74) * (0.2 + 0.8 * day), isSky ? 1.0 : 1.0 - exp(-dist * 0.7));
    } else {
        vec3 world = rel + cameraPosition;
        vec3 fogCol = mist;
#ifdef NETHER
        if (!isSky) {
            float heat = noise(world.xz * 0.09 + vec2(frameTimeCounter * 0.10, -frameTimeCounter * 0.06));
            float amount = max(dist - 8.0, 0.0) * 0.0085 * FOG_DENSITY * NETHER_FOG * (0.6 + 0.8 * heat);
            col = mix(col, fogCol, max(1.0 - exp(-amount), smoothstep(far * 0.7, far * 0.98, dist)));
        }
#elif defined(END)
        if (!isSky) {
            float amount = max(dist - 14.0, 0.0) * 0.0055 * FOG_DENSITY * END_FOG;
            col = mix(col, fogCol, max(1.0 - exp(-amount), smoothstep(far * 0.7, far * 0.98, dist)));
        }
#else
#if STYLE == 1
        float start = 8.0;
        float perBlock = 0.0125;
        float groundBase = 1.0;
#elif STYLE == 2
        float start = 18.0;
        float perBlock = 0.0045;
        float groundBase = 0.25;
#else
        float start = 28.0;
        float perBlock = 0.0028;
        float groundBase = 0.06;
#endif
        perBlock *= 1.0 + 0.5 * (1.0 - day) + 0.9 * rainStrength * FOG_RAIN;
        start *= FOG_START;
        // how much fog the player wants right now: time of day, caves, biome
        float east = smoothstep(-0.3, 0.3, sunDirWorld().x);
        float want = mix(FOG_NIGHT, FOG_DAY, day);
        want = mix(want, FOG_MORNING, duskAmount() * east);
        want = mix(want, FOG_EVENING, duskAmount() * (1.0 - east));
        want = mix(FOG_CAVE, want, outside);
        want *= mix(1.0, mix(1.0, SWAMP_FOG, IN_SWAMP) * mix(1.0, SNOW_FOG, IN_SNOW) * mix(1.0, DESERT_FOG, IN_DRY)
                       * mix(1.0, OCEAN_FOG, IN_OCEAN) * mix(1.0, JUNGLE_FOG, IN_LUSH), outside);
#ifdef BIOME_MOODS
        perBlock *= 1.0 + (0.90 * IN_SWAMP + 0.30 * IN_SNOW - 0.45 * IN_DRY + 0.45 * IN_LUSH - 0.20 * IN_OCEAN) * outside;
#endif
        float amount = max(dist - start, 0.0) * perBlock * FOG_DENSITY * want;
        // biome storms close the view right in
        float storm = blizzardAmount() * 0.030 + swampRainAmount() * 0.018
                    + downpourAmount() * 0.012 + seaStormAmount() * 0.008;
        amount += max(dist - 3.0, 0.0) * storm * outside * min(FOG_DENSITY, 1.5);
        // sand is a thin dusty haze that leaves the nearby ground clear
        amount += max(dist - 16.0, 0.0) * sandAmount() * 0.016 * outside * min(FOG_DENSITY, 1.5);

        // low mist: mornings, swamps, rain, and always in horror
        float low = groundBase + 0.5 * IN_SWAMP + 0.25 * rainStrength;
#ifdef MORNING_MIST
        low += 0.8 * duskAmount() * east;
#endif
        low = low * GROUND_MIST + max(GROUND_MIST - 1.0, 0.0) * 0.6;
        float mistAll = low * FOG_DENSITY * want;
        float ground = 0.0;
        if (!isSky && dist > 4.0 && outside > 0.001 && mistAll > 0.05) {
            float h0 = max(cameraPosition.y - float(MIST_LEVEL), -3.0) / (4.0 * MIST_HEIGHT);
            float h1 = max(world.y - float(MIST_LEVEL), -3.0) / (4.0 * MIST_HEIGHT);
            float dh = h1 - h0;
            float avg = abs(dh) < 0.01 ? exp(-h0) : (exp(-h0) - exp(-h1)) / dh;
            float base = min(avg, 1.8) * max(dist - 4.0, 0.0) * 0.016 * mistAll * outside;
            if (base > 0.004) {
                vec2 flow = vec2(frameTimeCounter * 0.09, -frameTimeCounter * 0.05) * MIST_SPEED;
                vec2 nearPoint = cameraPosition.xz + dir.xz * min(dist, 11.0);
#ifdef DETAILED_MIST
                float drift = noise(world.xz * 0.11 + flow) * 0.40 + noise(nearPoint * 0.20 - flow * 1.6) * 0.40
                            + noise(world.xz * 0.31 + flow * 2.0) * 0.20;
#else
                float drift = noise(nearPoint * 0.16 - flow * 1.4);
#endif
                ground = min(1.0 - exp(-base * (0.15 + 2.0 * smoothstep(0.30, 0.72, drift))), min(0.80 + 0.03 * mistAll, 0.92));
            }
        }

        vec3 sunD = sunDirWorld();
        vec3 lightD = sunHeight() > 0.0 ? sunD : -sunD;

#if STYLE != 1
        // clear air: far land loses a little colour and turns bluish
        if (!isSky) {
            float haze = smoothstep(24.0, max(far * 0.9, 96.0), dist) * day * (1.0 - rainStrength) * outside * AIR_HAZE;
            col = mix(col, luma(col) * vec3(0.90, 0.98, 1.12) + vec3(0.025, 0.045, 0.085), haze * 0.40);
        }
#endif
        if (!isSky) {
            col = mix(col, fogCol * (1.0 + 0.25 * (1.0 - day)) + vec3(0.015, 0.020, 0.028) * outside * (1.0 - day), ground);
            float fog = min(1.0 - exp(-amount), FOG_LIMIT);
#ifdef EDGE_FOG
            // hide the edge of the loaded world
            float side = max(length(rel.xz), abs(rel.y));
            fog = max(fog, smoothstep(far * 0.55, far * 0.85, side));
#endif
            col = mix(col, fogCol, clamp(fog, 0.0, 1.0));
        }
#if VOL_FOG > 0
        // drifting banks of fog with real depth: walk the view ray in a few steps
        // and add up how thick the air is along it
        float volWant = 0.30 + 0.85 * smoothstep(0.55, 0.10, abs(sunHeight())) + 0.35 * (1.0 - day)
                      + 0.60 * rainStrength + 0.80 * IN_SWAMP + 0.45 * IN_LUSH - 0.25 * IN_DRY;
        volWant *= outside * FOG_DENSITY * VOL_STRENGTH;
        if (volWant > 0.02) {
            const int steps = VOL_FOG == 2 ? 10 : 4;
            float reach = min(isSky ? 96.0 : dist, 96.0);
            float jitter = fract(52.98 * fract(dot(gl_FragCoord.xy, vec2(0.0671, 0.0058))));
            vec3 wind = vec3(0.55, 0.0, 0.30) * frameTimeCounter * MIST_SPEED;
            float thick = 0.0;
            for (int i = 0; i < steps; i++) {
                vec3 p = cameraPosition + dir * reach * (float(i) + jitter) / float(steps) + wind;
                float low = exp(-max(p.y - float(MIST_LEVEL), 0.0) / (9.0 * MIST_HEIGHT));
                float bank = noise(p.xz * 0.045 + p.y * 0.07);
                thick += low * smoothstep(0.36, 0.74, bank);
            }
            thick *= max(reach - 6.0, 0.0) / float(steps) * 0.032 * volWant;
            float amount = min(1.0 - exp(-thick), 0.70 * FOG_LIMIT);
            // looking toward the sun, the banks light up
            float facing = pow(max(dot(dir, lightD), 0.0), 4.0) * (1.0 - rainStrength);
            vec3 volCol = fogCol + mix(vec3(0.03, 0.05, 0.09), mix(vec3(0.035, 0.030, 0.018), vec3(0.18, 0.09, 0.025), duskAmount()), day)
                          * facing * (isSky ? 0.4 : 1.0 - smoothstep(32.0, 96.0, dist) * 0.6);
            col = mix(col, volCol, amount);
        }
#endif
#endif
    }

#if (defined(USE_SHAFTS) || defined(LIGHT_BEAMS)) && !defined(NETHER) && !defined(END)
    // how much the air can catch light: more with a low sun, damp places and
    // just after rain, less at noon and in dry air
    float shaftAir = 1.0;
#ifdef LIVING_SHAFTS
    float lowSun = 1.0 - smoothstep(0.15, 0.65, abs(sunHeight()));
    shaftAir = 0.65 + 0.75 * lowSun + 0.35 * IN_SWAMP + 0.30 * IN_LUSH - 0.30 * IN_DRY
             + 0.45 * smoothstep(0.1, 0.5, wetness) * (1.0 - rainStrength);
    // the air is never even, so beams slowly thicken and thin
    shaftAir *= 0.70 + 0.60 * noise(dir.xz * 3.0 + dir.y * 2.0 + frameTimeCounter * vec2(0.07, 0.04));
#endif
#endif

#ifdef USE_SHAFTS
    if (isEyeInWater == 0) {
        vec3 sunD = sunDirWorld();
        vec3 lightD = sunHeight() > 0.0 ? sunD : -sunD;
        float reach = min(dist, shadowDistance * 0.8);
        float jitter = fract(52.98 * fract(dot(gl_FragCoord.xy, vec2(0.0671, 0.0058))));
        float lit = 0.0;
        for (int i = 0; i < 8; i++) {
            vec3 p = dir * reach * (float(i) + jitter) / 8.0;
            vec3 sp = (shadowProjection * (shadowModelView * vec4(p, 1.0))).xyz;
            sp = distortShadow(sp) * 0.5 + 0.5;
            lit += step(sp.z - 0.001, texture2D(shadowtex1, sp.xy).r);
        }
        lit /= 8.0;
        float phase = 0.35 + 0.65 * pow(max(dot(dir, lightD), 0.0), 3.0);
        vec3 shaft = mix(mix(vec3(0.05, 0.08, 0.15), vec3(0.16, 0.02, 0.01), bloodAmount()), vec3(0.15, 0.12, 0.07), day);
        col += shaft * lit * phase * (reach / shadowDistance) * outside * (1.0 - rainStrength) * SHAFT_STRENGTH * 0.8 * shaftAir;
    }
#endif

#ifdef LIGHT_BEAMS
    // sun beams from the screen alone: walk toward the sun and count open sky
    if (isEyeInWater == 0) {
        bool isSun = sunHeight() > 0.0;
        vec3 lightView = normalize(isSun ? sunPosition : -sunPosition);
        vec3 lightD = isSun ? sunDirWorld() : -sunDirWorld();
        float toward = max(dot(dir, lightD), 0.0);
        float power = toward * toward * outside * (1.0 - rainStrength)
                    * smoothstep(0.02, 0.12, abs(sunHeight())) * smoothstep(0.0, 0.25, -lightView.z);
        // costs nothing when you look away from the sun or moon
        if (power > 0.01) {
            vec4 projected = gbufferProjection * vec4(lightView, 1.0);
            vec2 sunUV = projected.xy / projected.w * 0.5 + 0.5;
            power *= 1.0 - smoothstep(0.2, 0.8, max(abs(sunUV.x - 0.5), abs(sunUV.y - 0.5)) - 0.5);
            vec2 stride = (sunUV - texcoord) / 12.0;
            float jitter = fract(52.98 * fract(dot(gl_FragCoord.xy, vec2(0.0671, 0.0058))));
            vec2 at = texcoord + stride * jitter;
            float open = 0.0;
            float total = 0.0;
            float weight = 1.0;
            for (int i = 0; i < 12; i++) {
                // nearby gaps count most, which is what draws the streaks
                open += step(1.0, texture2D(depthtex0, clamp(at, 0.001, 0.999)).r) * weight;
                total += weight;
                weight *= 0.86;
                at += stride;
            }
            open = pow(open / total, 1.4);
            // low sun gives the strongest, warmest beams
            vec3 beam = isSun ? mix(vec3(0.58, 0.48, 0.29), vec3(0.92, 0.50, 0.17), duskAmount())
                              : mix(vec3(0.08, 0.13, 0.24), vec3(0.22, 0.03, 0.02), bloodAmount());
            // far land gets no more beam than the sky behind it, or it turns ghostly white
            float onWhat = isSky ? 0.18 : mix(0.85, 0.18, smoothstep(24.0, max(far * 0.7, 64.0), dist));
            col += beam * themeTint() * open * power * onWhat * SHAFT_STRENGTH * (1.0 - 0.5 * luma(col)) * shaftAir;
        }
    }
#endif

#if defined(LIVING_SHAFTS) && SHAFTS > 0 && !defined(NETHER) && !defined(END)
    // under water: rays fanning down from where the sun is
    if (isEyeInWater == 1 && sunHeight() > 0.0) {
        vec3 sunD = sunDirWorld();
        vec3 side = normalize(cross(sunD, vec3(0.0, 0.0, 1.0)));
        vec3 other = cross(sunD, side);
        vec2 around = vec2(dot(dir, side), dot(dir, other));
        around /= max(length(around), 0.001);
        float rays = noise(around * 4.0 + frameTimeCounter * 0.22) * noise(around * 7.0 - frameTimeCounter * 0.17 + 5.0);
        float toward = max(dot(dir, sunD), 0.0);
        col += vec3(0.20, 0.42, 0.46) * smoothstep(0.02, 0.75, rays) * toward * toward * smoothstep(0.0, 0.10, 1.0 - toward)
             * dayAmount() * outdoorAmount() * (1.0 - rainStrength) * SHAFT_STRENGTH * 0.38;
    }
#endif

#if defined(NETHER) && defined(EMBERS)
    if (isEyeInWater == 0) {
        col += vec3(0.10, 0.025, 0.0) * max(-dir.y, 0.0) * smoothstep(6.0, 48.0, dist);
        vec2 g = vec2(atan(dir.z, dir.x) * 22.0, dir.y * 22.0 - frameTimeCounter * 0.55);
        g.x += sin(g.y * 1.7) * 0.25;
        vec2 cell = floor(g);
        if (hash(cell) > 0.93 && dist > 3.0) {
            vec2 at = vec2(hash(cell + 3.0), hash(cell + 8.0)) * 0.7 + 0.15;
            float spark = smoothstep(0.11, 0.02, length(fract(g) - at));
            col += vec3(1.0, 0.36, 0.06) * spark * (0.6 + 0.4 * sin(frameTimeCounter * 4.0 + hash(cell) * 60.0)) * (1.0 - abs(dir.y));
        }
    }
#endif

#if defined(LIGHTNING) && !defined(NETHER) && !defined(END)
    float thunder = rainStrength * thunderStrength;
    if (thunder > 0.01) {
        float slot = floor(frameTimeCounter / 7.0);
        float since = mod(frameTimeCounter, 7.0) - hash(vec2(slot, 9.1)) * 5.0;
        float flash = step(0.5, hash(vec2(slot, 2.3))) * step(0.0, since)
                    * (exp(-since * 7.0) + 0.5 * exp(-abs(since - 0.3) * 12.0));
        col += vec3(0.22, 0.26, 0.36) * min(flash, 1.0) * thunder * outside * (isSky ? 1.0 : 0.55);
    }
#endif

#if defined(MOB_EYES) && defined(EYE_FOG)
    // eyes cut through fog (walls, water and glass still hide them)
    float covered = step(0.00002, texture2D(depthtex1, texcoord).r - depth);
    if (isEyeInWater == 0) {
        col = max(col, texture2D(colortex2, texcoord).rgb * 0.92 * (1.0 - covered));
#ifdef EYE_HALO
        vec2 px = vec2(1.0 / viewWidth, 1.0 / viewHeight) * viewHeight / 720.0;
        vec3 halo = vec3(0.0);
        for (int i = 0; i < 8; i++) {
            float ang = float(i) * 0.7854;
            vec2 o = vec2(cos(ang), sin(ang)) * px;
            halo += texture2D(colortex2, texcoord + o * (mod(float(i), 2.0) < 0.5 ? 4.0 : 9.0)).rgb;
        }
        col += halo * 0.11 * float(EYE_STRENGTH) * (1.0 - covered);
#endif
    }
#endif

    // Blindness and the Warden's Darkness close in around you
    float far0 = isSky ? 1000.0 : dist;
    col *= 1.0 - blindness * smoothstep(2.0, 7.0, far0);
    col *= 1.0 - darknessFactor * 0.92 * smoothstep(5.0, 18.0, far0);

    // ---- eye adaptation: look at the whole picture, then adjust slowly ----
    float exposure = 1.0;
#ifdef AUTO_BRIGHTNESS
    // only the middle of the buffer is ever read, so only those pixels do the work
    if (abs(texcoord.x - 0.5) < 0.02 && abs(texcoord.y - 0.5) < 0.02) {
    float lod = max(log2(max(viewWidth, viewHeight)) - 3.0, 0.0);
    float seen = 0.0;
    for (int x = 0; x < 3; x++) {
        for (int y = 0; y < 3; y++) {
            vec2 at = vec2(float(x), float(y)) * 0.28 + 0.22;
            float weight = (x == 1 && y == 1) ? 0.20 : 0.10;
            seen += luma(texture2D(colortex0, at, lod).rgb) * weight;
        }
    }
#if STYLE == 1
    float target = clamp(pow(0.16 / (seen + 0.02), 0.35), 0.88, 1.0 + 0.30 * AUTO_STRENGTH);
#else
    // dark places get help; an open night sky should still feel like night
    float boost = mix(0.12, 0.65, max(day, 1.0 - outside)) * (1.0 - 0.7 * rainStrength * outside);
    float target = clamp(pow(0.38 / (seen + 0.02), 0.45), 1.0 - 0.16 * AUTO_STRENGTH, 1.0 + boost * AUTO_STRENGTH);
#endif
    target = mix(1.0, target, min(AUTO_STRENGTH, 1.0));
    float last = unpackValue(texture2D(colortex5, vec2(0.5)).rg);
    // eyes close fast in bright light and open slowly in the dark
    float speed = target < last ? 2.5 : 0.9;
    exposure = last < 0.05 ? target : mix(last, target, 1.0 - exp(-clamp(frameTime, 0.0, 0.5) * speed));
    }
#endif

    gl_FragData[0] = vec4(col, 1.0);
    gl_FragData[1] = vec4(packValue(exposure), 0.0, 1.0);
}

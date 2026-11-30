// Shared by the lit, sky and fog code
uniform vec3 sunPosition;
uniform vec3 upPosition;
uniform mat4 gbufferModelViewInverse;
uniform float rainStrength;
uniform float wetness;
uniform float thunderStrength;
uniform float frameTimeCounter;
uniform int worldDay;
uniform int moonPhase;
uniform ivec2 eyeBrightnessSmooth;
// set in shaders.properties, fade in and out as you cross biomes
uniform float inSwamp;
uniform float inSnow;
uniform float inDry;
uniform float inOcean;
uniform float inLush;
uniform float inWarmSea;
uniform float inColdSea;
// Filled in by the Stillwatch Link mod: the mix of biomes around you, so they
// blend by distance. Without the mod swlActive is 0 and the shader uses its own.
uniform float swlActive;
uniform float swlSnow;
uniform float swlDry;
uniform float swlSwamp;
uniform float swlOcean;
uniform float swlLush;
#define IN_SNOW mix(inSnow, swlSnow, swlActive)
#define IN_DRY mix(inDry, swlDry, swlActive)
#define IN_SWAMP mix(inSwamp, swlSwamp, swlActive)
#define IN_OCEAN mix(inOcean, swlOcean, swlActive)
#define IN_LUSH mix(inLush, swlLush, swlActive)

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec3 sunDirWorld() { return normalize(mat3(gbufferModelViewInverse) * sunPosition); }
float sunHeight() { return dot(normalize(sunPosition), normalize(upPosition)); }
float dayAmount() { return smoothstep(-0.10, 0.20, sunHeight()); }
float duskAmount() { return 1.0 - smoothstep(0.02, 0.35, abs(sunHeight())); }

// every fourth night, horror style only
float bloodAmount() {
#if defined(BLOOD_MOON) && STYLE == 1
    return step(2.5, mod(float(worldDay), 4.0)) * (1.0 - dayAmount());
#else
    return 0.0;
#endif
}

// 1 outside, 0 deep in a cave
float outdoorAmount() { return smoothstep(10.0, 140.0, float(eyeBrightnessSmooth.y)); }

// the horror colour theme (plain white in the other styles)
vec3 themeTint() {
#if STYLE == 1
#if HORROR_THEME == 1
    vec3 t = vec3(1.35, 0.62, 0.55);
#elif HORROR_THEME == 2
    vec3 t = vec3(0.86, 1.18, 0.62);
#elif HORROR_THEME == 3
    vec3 t = vec3(1.05, 0.72, 1.35);
#elif HORROR_THEME == 4
    vec3 t = vec3(THEME_RED, THEME_GREEN, THEME_BLUE);
#else
    vec3 t = vec3(0.86, 0.98, 1.10);
#endif
    t /= mix(1.0, max(luma(t), 0.2), 0.7);
    return mix(vec3(1.0), t, THEME_STRENGTH);
#else
    return vec3(1.0);
#endif
}

// ---- weather that depends on where you are (0..1.5) ----
float weatherPower() {
#ifdef BIOME_WEATHER
    return rainStrength * (1.0 + 0.5 * thunderStrength) * WEATHER_STRENGTH;
#else
    return 0.0;
#endif
}
float blizzardAmount()  { return weatherPower() * IN_SNOW; }
float sandAmount()      { return min(weatherPower(), 1.0) * IN_DRY * (1.0 - IN_SNOW) * SANDSTORM; }
float seaStormAmount()  { return weatherPower() * IN_OCEAN; }
float swampRainAmount() { return weatherPower() * IN_SWAMP; }
float downpourAmount()  { return weatherPower() * IN_LUSH; }

// sky colour without sun, moon or clouds. Fog uses it too, so they always match.
vec3 skyBase(vec3 dir) {
    float day = dayAmount();
    float dusk = duskAmount();
    float up = clamp(dir.y, 0.0, 1.0);
#if STYLE == 1
    vec3 zenith  = mix(vec3(0.004, 0.008, 0.022), vec3(0.13, 0.23, 0.38), day);
    vec3 horizon = mix(vec3(0.055, 0.080, 0.122), vec3(0.34, 0.39, 0.40), day);
    horizon = mix(horizon, vec3(0.36, 0.17, 0.12), dusk * 0.6);
    float blood = bloodAmount();
    zenith = mix(zenith, vec3(0.045, 0.004, 0.006), blood);
    horizon = mix(horizon, vec3(0.13, 0.025, 0.025), blood);
#else
    vec3 zenith  = mix(vec3(0.010, 0.018, 0.048), vec3(0.25, 0.47, 0.86), day);
    vec3 horizon = mix(vec3(0.050, 0.072, 0.128), vec3(0.66, 0.79, 0.94), day);
    // warm band toward the sun, rosy away from it
    float toSun = max(dot(normalize(dir.xz + 1e-4), normalize(sunDirWorld().xz + 1e-4)), 0.0);
    vec3 dusky = mix(vec3(0.62, 0.40, 0.52), vec3(1.00, 0.54, 0.24), toSun * toSun);
    horizon = mix(horizon, dusky, dusk * 0.85);
    zenith = mix(zenith, vec3(0.20, 0.25, 0.52), dusk * 0.6);
#endif
    vec3 c = mix(horizon, zenith, pow(smoothstep(0.0, 0.75, up), 0.65));

    // overcast
    float grey = mix(0.045, 0.52, day) * (1.0 - 0.45 * thunderStrength);
    c = mix(c, vec3(0.92, 0.97, 1.06) * grey, rainStrength * 0.88);
    float lit = 0.12 + 0.88 * day;
#ifdef BIOME_MOODS
    float low = 1.0 - smoothstep(0.0, 0.45, up);
    c *= mix(vec3(1.0), vec3(0.84, 1.04, 0.74), IN_SWAMP * (0.35 + 0.65 * low));
    c *= mix(vec3(1.0), vec3(1.05, 1.07, 1.12), IN_SNOW * low);
    c *= mix(vec3(1.0), vec3(1.14, 1.01, 0.82), IN_DRY * low);
    c *= mix(vec3(1.0), vec3(0.90, 1.00, 1.08), IN_OCEAN * low);
    c *= mix(vec3(1.0), vec3(0.90, 1.04, 0.94), IN_LUSH * low);
#endif
    c = mix(c, vec3(0.72, 0.76, 0.83) * lit, clamp(blizzardAmount(), 0.0, 1.0) * 0.75);
    c = mix(c, vec3(0.70, 0.64, 0.53) * lit, sandAmount() * 0.9);
    c = mix(c, vec3(0.26, 0.33, 0.39) * lit, clamp(seaStormAmount() * 0.6, 0.0, 1.0));
    c = mix(c, vec3(0.24, 0.31, 0.20) * lit, clamp(swampRainAmount() * 0.7, 0.0, 1.0));
    return c * themeTint();
}

// the player's own fog colour and brightness
vec3 fogLook(vec3 c) {
#if FOG_COLOR > 0
#if FOG_COLOR == 1
    vec3 t = vec3(1.00, 0.72, 0.45);
#elif FOG_COLOR == 2
    vec3 t = vec3(0.55, 0.74, 1.00);
#elif FOG_COLOR == 3
    vec3 t = vec3(0.92, 0.93, 0.95);
#elif FOG_COLOR == 4
    vec3 t = vec3(0.74, 0.50, 1.00);
#else
    vec3 t = vec3(FOG_RED, FOG_GREEN, FOG_BLUE);
#endif
    vec3 painted = t * (luma(c) / max(luma(t), 0.15));
    c = mix(c, painted, FOG_COLOR_STRENGTH);
#endif
    return c * FOG_BRIGHTNESS;
}

// the colour the world fades into
vec3 mistColor(vec3 dir, vec3 fogColorIn) {
#ifdef NETHER
    return fogLook((fogColorIn * 0.6 + vec3(0.06, 0.012, 0.0)) * themeTint());
#elif defined(END)
    return fogLook(vec3(0.055, 0.030, 0.085) * themeTint());
#elif SKY_SOURCE == 1 || defined(MOD_DIM)
    return fogLook(fogColorIn);
#else
    vec3 c = skyBase(normalize(vec3(dir.x, max(dir.y, 0.0) * 0.5 + 0.02, dir.z)));
    return mix(vec3(0.008, 0.010, 0.014), fogLook(c), outdoorAmount());
#endif
}

// the bright air around the sun or moon. Sky and fog add exactly this, so land
// far away can never turn whiter than the sky behind it.
vec3 skyGlow(vec3 dir) {
    vec3 sunD = sunDirWorld();
    float toward = max(dot(dir, sunHeight() > 0.0 ? sunD : -sunD), 0.0);
    float p = toward * toward;
    vec3 g = mix(mix(vec3(0.022, 0.035, 0.065), vec3(0.09, 0.01, 0.006), bloodAmount()),
                 mix(vec3(0.080, 0.070, 0.042), vec3(0.28, 0.12, 0.03), duskAmount()), dayAmount());
    return g * p * p * p * SUN_GLOW * (1.0 - rainStrength);
}

// the colour of the sky right behind something, which is what it fades into
vec3 airColor(vec3 dir, vec3 fogColorIn) {
#if defined(NETHER) || defined(END) || SKY_SOURCE == 1 || defined(MOD_DIM)
    return mistColor(dir, fogColorIn);
#else
    vec3 c = skyBase(dir) + skyGlow(dir);
    c = mix(fogLook(c), c, smoothstep(0.0, 0.3, dir.y));
    c = mix(c, mistColor(dir, fogColorIn), clamp(blizzardAmount() + sandAmount(), 0.0, 0.88));
    return mix(vec3(0.008, 0.010, 0.014), c, outdoorAmount());
#endif
}

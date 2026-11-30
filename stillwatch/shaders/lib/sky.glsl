// The whole sky, in world direction. Also used for water reflections.
vec3 worldSky(vec3 dir, vec3 fogColorIn, bool full) {
#ifdef NETHER
    return mistColor(dir, fogColorIn);
#elif defined(END)
    vec3 mist = mistColor(dir, fogColorIn);
    vec2 cell = floor(dir.xz / (abs(dir.y) + 0.35) * 170.0);
    float neb = noise(dir.xz / (abs(dir.y) + 0.4) * 2.5 + frameTimeCounter * 0.015);
    vec3 e = mix(mist, vec3(0.015, 0.005, 0.030) + vec3(0.10, 0.03, 0.15) * neb * neb, smoothstep(0.0, 0.35, abs(dir.y)));
    float wave = noise(dir.xz * 3.0 + frameTimeCounter * 0.03);
    float ribbon = pow(max(1.0 - abs(dir.y - 0.18 - 0.28 * wave) * 7.0, 0.0), 2.0);
    e += mix(vec3(0.05, 0.16, 0.14), vec3(0.18, 0.04, 0.22), wave) * ribbon * (0.35 + 0.65 * noise(dir.xz * 11.0 - frameTimeCounter * 0.05));
    return e + vec3(0.65, 0.50, 0.95) * step(0.994, hash(cell)) * smoothstep(0.05, 0.3, abs(dir.y));
#else
    vec3 mist = mistColor(dir, fogColorIn);
    if (outdoorAmount() <= 0.001) return mist;
    float day = dayAmount();
    float dusk = duskAmount();
    float blood = bloodAmount();
    float up = clamp(dir.y, 0.0, 1.0);
    vec3 sunD = sunDirWorld();
    float clear = 1.0 - rainStrength;
    vec3 sky = skyBase(dir) + skyGlow(dir);

    // sun
    float toSun = max(dot(dir, sunD), 0.0);
#if STYLE == 1
    sky += vec3(0.55, 0.55, 0.46) * (pow(toSun, 600.0) + 0.10 * pow(toSun, 12.0)) * day * clear;
#else
    vec3 sunTint = mix(vec3(1.0, 0.94, 0.80), vec3(1.0, 0.62, 0.30), dusk);
    sky += sunTint * (smoothstep(0.99920, 0.99955, toSun) + 0.28 * pow(toSun, 350.0) + mix(0.07, 0.03, dusk) * pow(toSun, 14.0))
         * smoothstep(-0.08, 0.02, sunD.y) * clear;
#endif

    // moon and stars
    vec3 moonD = -sunD;
    float toMoon = dot(dir, moonD);
    float night = (1.0 - day) * clear;
    vec3 moonCol = mix(vec3(0.82, 0.88, 0.95), vec3(0.95, 0.20, 0.10), blood);
    if (full && dir.y > 0.0 && night > 0.0) {
        vec2 cell = floor(dir.xz / (dir.y + 0.4) * 190.0);
        float stars = step(0.995, hash(cell)) * (0.55 + 0.45 * sin(frameTimeCounter * 1.7 + hash(cell + 7.0) * 40.0));
        sky += vec3(0.70, 0.78, 0.95) * stars * night * night * night * smoothstep(0.05, 0.35, up);
    }
    float disc = smoothstep(0.99855, 0.99885, toMoon);
    if (disc > 0.0) {
        vec3 side = normalize(cross(moonD, vec3(0.0, 0.0, 1.0)));
        vec3 top = cross(side, moonD);
        vec2 face = vec2(dot(dir, side), dot(dir, top)) * 55.0;
        float craters = full ? noise(face * 1.6 + 3.0) * 0.65 + noise(face * 4.0) * 0.35 : 0.5;
        // moon phases: a dark circle slides across the face
        float lightSide = 1.0;
        if (moonPhase > 0) {
            float shift = (moonPhase < 4 ? 1.45 : -1.45) * abs(4.0 - float(moonPhase));
            lightSide = smoothstep(2.5, 3.1, length(face - vec2(shift, 0.0)));
        }
        sky = mix(sky, moonCol * (0.55 + 0.55 * craters), disc * night * (0.07 + 0.93 * lightSide));
    }
    float m = max(toMoon, 0.0);
    sky += moonCol * (pow(m, 250.0) * 0.20 + pow(m, 14.0) * 0.06) * night;

#ifdef SHOOTING_STARS
    // now and then a star streaks across a clear night
    if (full && night > 0.5 && dir.y > 0.15) {
        float slot = floor(frameTimeCounter / 9.0);
        float age = fract(frameTimeCounter / 9.0) * 9.0;
        if (age < 0.9 && hash(vec2(slot, 3.7)) > 0.45) {
            vec2 p = dir.xz / (dir.y + 0.4);
            vec2 from = vec2(hash(vec2(slot, 1.1)), hash(vec2(slot, 2.2))) * 1.4 - 0.7;
            float turn = hash(vec2(slot, 5.5)) * 6.2831;
            vec2 way = vec2(cos(turn), sin(turn));
            vec2 rel = p - (from + way * age * 0.9);
            float along = clamp(dot(rel, way), -0.22, 0.0);
            float off = length(rel - way * along);
            sky += vec3(0.85, 0.92, 1.0) * smoothstep(0.006, 0.001, off) * (1.0 + along / 0.22) * sin(age / 0.9 * 3.14159) * night;
        }
    }
#endif
#ifdef CHRISTMAS
    // northern lights: slow green and violet curtains
    if (night > 0.0 && dir.y > 0.05) {
        vec2 p = dir.xz / (dir.y + 0.25);
        float bend = noise(p * 0.9 + vec2(frameTimeCounter * 0.02, 0.0));
        float band = pow(max(1.0 - abs(sin(p.y * 2.2 + bend * 4.0)), 0.0), 5.0);
        float rays = 0.45 + 0.55 * noise(vec2(p.x * 14.0 + frameTimeCounter * 0.12, p.y * 1.5));
        vec3 hue = mix(vec3(0.10, 0.85, 0.45), vec3(0.50, 0.20, 0.80), smoothstep(0.35, 0.75, noise(p * 0.5 + 7.0)));
        sky += hue * band * rays * smoothstep(0.05, 0.30, dir.y) * night * 0.45;
    }
#endif
#ifdef CLOUDS
    if (dir.y > 0.015) {
#if CLOUD_STYLE == 0
        float wind = 1.0 + 3.0 * (blizzardAmount() + sandAmount() + seaStormAmount());
        vec2 p = dir.xz / (dir.y + 0.12) * 1.7 + vec2(frameTimeCounter * 0.012, frameTimeCounter * 0.005) * wind;
        float n = noise(p) * 0.52 + noise(p * 2.4 + 5.0) * 0.30;
        n += full ? noise(p * 5.3 + 11.0) * 0.18 : 0.09;
        float amount = clamp((CLOUD_AMOUNT - 1.0) * 0.20 + 0.30 * rainStrength, -0.3, 0.35);
        float cover = smoothstep(0.50 - amount, 0.76 - amount * 0.6, n) * smoothstep(0.015, 0.22, dir.y)
                    * clamp(CLOUD_AMOUNT * 2.0, 0.0, 1.0);
        float edge = 0.5;
        if (cover > 0.0) {
            // bright on the side facing the sun or moon, heavier underneath
            if (full) {
                vec2 q = p + sunD.xz * (sunHeight() > 0.0 ? 0.22 : -0.22);
                float toward = noise(q) * 0.52 + noise(q * 2.4 + 5.0) * 0.30 + 0.09;
                edge = clamp((n - toward) * 3.5 + 0.45, 0.0, 1.0);
            }
        }
#else
        // blocky clouds with real thickness: walk up through the cloud layer
        float wind = 1.0 + 3.0 * (blizzardAmount() + sandAmount() + seaStormAmount());
        vec2 drift = vec2(frameTimeCounter * 0.07, frameTimeCounter * 0.02) * wind;
        float amount = clamp((CLOUD_AMOUNT - 1.0) * 0.16 + 0.26 * rainStrength, -0.3, 0.3);
        float cover = 0.0;
        float edge = 0.0;
        vec2 along = dir.xz / (dir.y + 0.04) * 5.0;
        for (int i = 0; i < 6; i++) {
            vec2 cell = floor(along * (1.0 + 0.032 * float(i)) + drift);
            float n = noise(cell * 0.17) * 0.72 + noise(cell * 0.43 + 9.0) * 0.28;
            // rounder tops: the upper layers need a denser cell
            if (n > 0.62 - amount + 0.012 * float(i)) {
                cover = 1.0;
                // 0 is the flat underside, higher means a lit side wall
                edge = i == 0 ? 0.30 : 0.55 + 0.09 * float(i);
                break;
            }
        }
        cover *= smoothstep(0.04, 0.24, dir.y) * clamp(CLOUD_AMOUNT * 2.0, 0.0, 1.0);
#endif
        if (cover > 0.0) {
#if STYLE == 1
            vec3 dayCloud = mix(vec3(0.15, 0.18, 0.23), vec3(0.50, 0.51, 0.49), edge);
#else
            vec3 dayCloud = mix(vec3(0.56, 0.64, 0.78), vec3(1.00, 0.98, 0.94), edge);
#endif
            dayCloud = mix(dayCloud, mix(vec3(0.40, 0.25, 0.40), vec3(1.00, 0.58, 0.32), edge), dusk * 0.85);
            vec3 nightCloud = mix(vec3(0.018, 0.024, 0.042), vec3(0.075, 0.100, 0.165), edge);
            nightCloud += vec3(0.09, 0.0, 0.0) * blood;
            vec3 cloud = mix(nightCloud, dayCloud, day);
            cloud = mix(cloud, skyBase(vec3(dir.x, 0.05, dir.z)) * (0.75 + 0.25 * edge), rainStrength);
            sky = mix(sky, cloud * mix(vec3(1.0), themeTint(), 0.6), cover * (CLOUD_STYLE == 1 ? 0.80 : 0.92));
        }
#ifdef HIGH_CLOUDS
        if (full) {
            vec2 hp = dir.xz / (dir.y + 0.25) * vec2(1.1, 4.0) + vec2(frameTimeCounter * 0.004, 0.0);
            float wisp = smoothstep(0.55, 0.85, noise(hp) * 0.65 + noise(hp * 2.7) * 0.35) * smoothstep(0.08, 0.35, dir.y);
            vec3 wispCol = mix(vec3(0.045, 0.060, 0.095), vec3(0.88, 0.92, 0.98), day);
            wispCol = mix(wispCol, vec3(1.0, 0.55, 0.45), dusk * 0.7);
            sky = mix(sky, wispCol * themeTint(), wisp * 0.40 * clear * (1.0 - blood) * clamp(CLOUD_AMOUNT, 0.0, 1.0));
        }
#endif
    }
#endif
#ifdef RAINBOW
    // just after rain: a faint bow 42 degrees around the point opposite the sun
    float after = smoothstep(0.08, 0.55, wetness) * clear * clear * day * (1.0 - IN_SNOW) * (1.0 - IN_DRY);
    float bow = (dot(dir, -sunD) - 0.722) / 0.042; // 0 red outer edge, 1 violet inner edge
    if (after > 0.001 && bow > 0.0 && bow < 1.0 && dir.y > 0.0 && sunD.y > 0.0) {
        vec3 hue = clamp(vec3(1.5 - 3.0 * bow, 1.2 - 3.0 * abs(bow - 0.45), 3.0 * bow - 1.2), 0.0, 1.0);
        hue.r += 0.35 * smoothstep(0.8, 1.0, bow);
        float soft = smoothstep(0.0, 0.22, bow) * smoothstep(1.0, 0.78, bow);
        sky = mix(sky, hue * 0.85 + 0.12, 0.36 * after * soft * smoothstep(0.0, 0.12, dir.y));
    }
#endif
    // the horizon wears the fog colour, so land and sky always meet cleanly
    sky = mix(fogLook(sky), sky, smoothstep(0.0, 0.3, dir.y));
    // heavy weather swallows the sky
    float swallow = clamp(blizzardAmount() + sandAmount(), 0.0, 0.88);
    sky = mix(sky, mist, swallow);
    return mix(mist, sky, outdoorAmount());
#endif
}

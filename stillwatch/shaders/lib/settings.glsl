// Stillwatch v4.0.0-beta1 settings (shown in Shader Options)
#define STYLE 0 // [0 1 2]
#define SKY_SOURCE 0 // [0 1]

// brightness
#define AUTO_BRIGHTNESS
#define AUTO_STRENGTH 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define BRIGHTNESS 1.0 // [0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4]
#define NIGHT_VISION 2 // [1 2 3]
#define SUN_STRENGTH 1.0 // [0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4]
#define TORCH_STRENGTH 1.0 // [0.6 0.8 1.0 1.2 1.4]
#define TORCH_WARMTH 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25]

// colour
#define SATURATION 1.0 // [0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4]
#define CONTRAST 1.0 // [0.8 0.9 1.0 1.1 1.2]
#define VIGNETTE 1.0 // [0.0 0.5 1.0 1.5]

// horror style
#define HORROR_THEME 0 // [0 1 2 3 4]
#define THEME_STRENGTH 0.7 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define THEME_RED 1.0 // [0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4]
#define THEME_GREEN 0.8 // [0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4]
#define THEME_BLUE 0.8 // [0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4]
#define INSANITY 1 // [0 1 2]
#define GRAIN 1 // [0 1 2]
#define BLOOD_MOON

// weather and fog
#define FOG_DENSITY 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define WEATHER_STRENGTH 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define BIOME_WEATHER
#define BIOME_MOODS
#define MORNING_MIST
#define DETAILED_MIST
#define LIGHTNING
#define WET_GROUND
#define EMBERS

// sky
#define CLOUDS
#define HIGH_CLOUDS
#define CLOUD_AMOUNT 1.0 // [0.0 0.5 0.75 1.0 1.25 1.5]

// water
#define WATER_WAVES
#define WAVE_HEIGHT 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0]
#define WATER_CLARITY 1.0 // [0.5 0.75 1.0 1.25 1.5]
#define WATER_DEPTH
#define FULL_REFLECTIONS
#define CAUSTICS
#define RAIN_RIPPLES

// lighting
#define SHADOWS
const int shadowMapResolution = 512; // [512 1024 2048]
const float shadowDistance = 48.0; // [32.0 48.0 64.0 96.0]
#define SHADOW_SOFTNESS 1 // [0 1 2]
//#define LIGHT_SHAFTS
#define BLOOM
#define BLOOM_STRENGTH 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0]
#define BOUNCE_LIGHT
#define HAND_LIGHT
#define FLICKER

// extras
#define WAVING_PLANTS
#define GLOWING_ORES
#define MOB_EYES
#define EYE_COLOR 0 // [0 1 2]
#define EYE_STRENGTH 2 // [1 2 3]
#define EYE_FOG
#define EYE_HALO

// keeps every on/off option visible in the shader menu
#ifdef AUTO_BRIGHTNESS
#endif
#ifdef BLOOD_MOON
#endif
#ifdef BIOME_WEATHER
#endif
#ifdef BIOME_MOODS
#endif
#ifdef MORNING_MIST
#endif
#ifdef DETAILED_MIST
#endif
#ifdef LIGHTNING
#endif
#ifdef WET_GROUND
#endif
#ifdef EMBERS
#endif
#ifdef CLOUDS
#endif
#ifdef HIGH_CLOUDS
#endif
#ifdef WATER_WAVES
#endif
#ifdef WATER_DEPTH
#endif
#ifdef FULL_REFLECTIONS
#endif
#ifdef CAUSTICS
#endif
#ifdef RAIN_RIPPLES
#endif
#ifdef SHADOWS
#endif
#ifdef LIGHT_SHAFTS
#endif
#ifdef BLOOM
#endif
#ifdef BOUNCE_LIGHT
#endif
#ifdef HAND_LIGHT
#endif
#ifdef FLICKER
#endif
#ifdef WAVING_PLANTS
#endif
#ifdef GLOWING_ORES
#endif
#ifdef MOB_EYES
#endif
#ifdef EYE_FOG
#endif
#ifdef EYE_HALO
#endif

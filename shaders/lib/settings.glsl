// ChuklLite settings (shown in the in-game Shader Options menu)

// ---- Look ----
// Sun color: 0 = warm golden, 1 = neutral clean, 2 = cool bright
#define SUN_STYLE 0 // [0 1 2]
// Sky color richness (1.0 = vanilla)
#define SKY_COLOR_BOOST 1.15 // [1.0 1.15 1.3]
// Color strength (1.0 = normal)
#define SATURATION 1.18 // [1.0 1.06 1.12 1.18 1.25 1.3]
// Light/dark contrast
#define CONTRAST 1.1 // [1.0 1.04 1.08 1.1 1.14 1.2]
// Dark corners of the screen
#define VIGNETTE 0.6 // [0.0 0.3 0.6 0.9]
// Where distance fog starts (higher = further away)
#define FOG_START 0.55 // [0.35 0.45 0.55 0.65 0.8]
// Torches and lava give a warm orange glow
#define COLORED_LIGHT
#define LIGHT_WARMTH 1.0 // [0.5 1.0 1.5]

// ---- Shadows ----
#define SHADOWS
const int shadowMapResolution = 512; // [512 1024 2048]
const float shadowDistance = 32.0; // [32.0 48.0 64.0 96.0]
// 0 = sharp (fastest), 1 = middle, 2 = soft (slowest)
#define SHADOW_SOFTNESS 1 // [0 1 2]

// ---- Effects ----
//#define BLOOM
#define BLOOM_QUALITY 1 // [1 2]
//#define SUN_RAYS

// ---- Plants ----
#define WAVING_PLANTS
#define WAVE_STRENGTH 1.0 // [0.5 1.0 1.5 2.0]

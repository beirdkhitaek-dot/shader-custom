# Stillwatch v5.1.0-beta1 - Featherweight

A Minecraft shader for Iris, made to run on phones.

## New in v5.1.0

- **Stillwatch Ultra Light**, a second download. A tiny version of Stillwatch with no shadows, no post effects and no extra passes. Fog, sky, torch light, waving plants and water are worked out per vertex. It keeps the three styles (Natural, Horror, Cinematic) as simple colour looks and uses the vanilla sun, moon and clouds.
- The normal look of Stillwatch now also has its own shader, **Halcyon** (the old ChuklLite, rebuilt): same engine, no horror styles.

## Fixed in v5.0.1

- Particles (smoke, dust, block bits, splashes) now catch the sun and torch light.
- Rain and snow light up near torches and the torch in your hand.
- Chests, signs, banners and other block entities, and the item in your hand, are lit by their own rules.

## New in v5.0.0

- **Far land fades into the sky** behind it: no more ghostly white trees.
- **Soft Shade Light**: shaded sides are no longer almost black (Lighting menu).
- **Water Reflections** of trees, hills and builds.
- **Blocky clouds** with thickness (or Soft), and cloud shadows on the land.
- **Shiny Blocks**, glowing crystals and sculk, coloured light from soul and redstone torches in your hand.
- Sun through leaves, moon phases, shooting stars, underwater wobble, heat haze, smooth edges.

## New in v4.6.0

- **Volumetric Fog**: drifting fog banks, strongest morning, evening, rain and swamps.
- **Ambient Occlusion**: soft shade in corners.
- Both cost some FPS. Potato turns both off; Phone keeps only light fog.

## New in v4.5.0

- **Living Light**: beams are stronger with a low sun, in damp places and after rain, drift slowly, and appear under water.
- Wind gusts travel across plants, which lean in storms. New **Wind Strength** slider.
- Using a mod that already sways plants? Turn **Waving Plants** off.

## New in v4.4.0

- Works with the optional **Stillwatch Link** mod (Forge 1.20.1): biomes blend by distance.

## New in v4.3.0

- **Plants are lit properly**: grass and flowers now take light like the ground, and leaves are less black.
- **Christmas Mode** (off by default): snowy rain, frost, northern lights, cosy lamps.
- **Potato** profile: the lightest one.

## New in v4.2.0

- Moving between biomes now blends over several seconds instead of switching at once.
- **Distance Haze**: far land turns a little softer and bluer on clear days.
- **Rainbow After Rain**: faint, opposite a low sun (morning or late afternoon).
- The ground stays wet longer after rain.
- Rain splashes no longer look like bright blue squares.
- Modded swamps and oceans are recognised when the mod labels them that way.

## Changed in v4.1.2

- Storms redone as soft haze: no more flying dashes or specks on screen, and no solid orange sky. Snow still falls as the game draws it.
- New **Sandstorm** slider in Weather and Fog (0 turns it off).

## Fixed in v4.1.1
- Blizzard, sandstorm and jungle mist now work on Minecraft 1.20.1 (Oculus).

## Added in v4.1.0
- **Light shafts** that work without shadows, so the Phone profile has them too.
  You see them when looking toward a low sun or moon behind trees or hills.
- **A full Fog menu:** amount, start distance, thickest fog, day, night, morning,
  evening, rain and cave fog, ground mist (amount, height, level, drift).
- **Fog color:** match the sky, warm gold, cool blue, white, purple or your own.
- **Fog by place:** swamp, snow, desert, ocean, jungle, Nether, End, underwater.

## How to use
1. Put `Stillwatch-v5.1.0-beta1.zip` in your `shaderpacks` folder (don't unzip it).
2. Video Settings > Shader Packs > pick Stillwatch.
3. In Shader Pack Settings choose the **Phone** profile on a phone.
4. Fog: open the **Fog** menu. Shafts: **Lighting** > Light Shafts.

## More FPS
Phone profile, resolution scale around 70% in your launcher, render distance 5-6,
keep Sodium installed. Light Shafts and Auto Brightness can be turned off.

Based on ChuklLite (MIT). See LICENSE.

package stillwatch.test;

import net.fabricmc.api.ClientModInitializer;
import net.irisshaders.iris.api.v0.IrisApi;
import net.minecraft.client.Minecraft;
import net.minecraft.client.Screenshot;
import net.minecraft.core.BlockPos;
import net.minecraft.resources.ResourceKey;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.level.biome.Biome;
import net.minecraft.world.level.biome.Biomes;
import net.minecraft.world.level.levelgen.Heightmap;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.concurrent.atomic.AtomicBoolean;

/** Plays through a list of places and weathers, taking a screenshot of each. */
public class Shots implements ClientModInitializer {
    private final Minecraft mc() { return Minecraft.getInstance(); }

    @Override
    public void onInitializeClient() {
        Thread script = new Thread(() -> {
            try {
                run();
            } catch (Throwable e) {
                System.out.println("STILLWATCH-TEST: FAILED " + e);
                e.printStackTrace();
            }
            mc().execute(() -> mc().stop());
        }, "stillwatch-shots");
        script.setDaemon(true);
        script.start();
    }

    private void run() throws Exception {
        long deadline = System.currentTimeMillis() + 600_000;
        while (true) {
            Thread.sleep(2000);
            Minecraft mc = mc();
            if (mc != null && mc.submit(() -> mc.level != null && mc.player != null && mc.screen == null).join()) break;
            if (System.currentTimeMillis() > deadline) throw new IllegalStateException("world never loaded");
        }
        System.out.println("STILLWATCH-TEST: world loaded");
        client(() -> {
            mc().options.hideGui = true;
            mc().options.renderDistance().set(6);
            mc().options.simulationDistance().set(5);
        });

        cmd("gamerule advance_time false");
        cmd("gamerule advance_weather false");
        cmd("gamerule spawn_mobs false");
        cmd("gamemode spectator @a");
        if (System.getenv("STILLWATCH_QUICK") != null) {
            lightReach();
            return;
        }

        style("");
        go(Biomes.PLAINS, 6, 8);
        shot("01_plains_noon", 6000, "clear");
        shot("02_plains_sunset", 12600, "clear");
        shot("03_plains_night", 18000, "clear");
        shot("04_plains_morning", 23500, "clear");
        shot("05_plains_rain", 6000, "rain");
        go(Biomes.SNOWY_PLAINS, 5, 5);
        shot("06_snow_clear", 6000, "clear");
        shot("07_snow_blizzard", 6000, "thunder");
        go(Biomes.DESERT, 5, 5);
        shot("08_desert_clear", 6000, "clear");
        shot("09_desert_sandstorm", 6000, "thunder");
        go(Biomes.WARM_OCEAN, 8, 22);
        shot("10_warm_ocean", 6000, "clear");
        go(Biomes.COLD_OCEAN, 8, 22);
        shot("11_cold_ocean", 6000, "clear");
        shot("12_cold_ocean_storm", 6000, "thunder");
        go(Biomes.SWAMP, 5, 10);
        shot("13_swamp", 6000, "clear");
        shot("14_swamp_rain", 6000, "rain");
        go(Biomes.JUNGLE, 10, 15);
        shot("15_jungle_rain", 6000, "rain");

        go(Biomes.FOREST, 3, 8);
        // a closed room with one torch, to check indoor brightness
        cmd("execute at @p run fill ~-4 ~-2 ~-4 ~4 ~4 ~4 minecraft:oak_planks hollow");
        cmd("execute at @p run setblock ~2 ~-1 ~2 minecraft:torch");
        shot("16_room_torch", 6000, "clear");

        go(Biomes.WARM_OCEAN, -3, 5);
        shot("25_underwater", 6000, "clear");
        go(Biomes.PLAINS, 6, 8);
        cmd("execute at @p run fill ~-4 ~-30 ~-4 ~4 ~-22 ~4 minecraft:stone hollow");
        cmd("execute at @p run setblock ~3 ~-29 ~3 minecraft:torch");
        cmd("execute at @p run tp @p ~ ~-28 ~ 30 10");
        wait(60);
        shot("26_cave_torch", 6000, "clear");

        style("STYLE=1\nHORROR_THEME=1\n");
        go(Biomes.PLAINS, 6, 8);
        shot("17_horror_red_night", 18000, "clear");
        shot("18_horror_red_day", 6000, "clear");
        style("STYLE=1\nHORROR_THEME=2\n");
        shot("19_horror_green_day", 6000, "clear");
        style("STYLE=2\n");
        shot("20_cinematic_sunset", 12600, "clear");
        // the Phone profile
        style("SHADOWS=false\nBLOOM=false\nBOUNCE_LIGHT=false\nHIGH_CLOUDS=false\nFULL_REFLECTIONS=false\nDETAILED_MIST=false\nWATER_DEPTH=false\nWET_GROUND=false\nRAIN_RIPPLES=false\nEYE_HALO=false\nSHADOW_SOFTNESS=0\n");
        shot("21_phone_day", 6000, "clear");
        go(Biomes.WARM_OCEAN, 8, 22);
        shot("22_phone_ocean", 6000, "clear");

        style("");
        go(Biomes.FOREST, 2, 0);
        cmd("execute at @p run tp @p ~ ~ ~ 80 -8");
        wait(20);
        shot("27_shafts_evening", 11300, "clear");
        style("SHAFTS=0\n");
        shot("28_shafts_off", 11300, "clear");
        style("SHAFTS=2\n");
        shot("29_shafts_full", 11300, "clear");
        style("");
        cmd("execute at @p run tp @p ~ ~ ~ -80 -8");
        wait(20);
        shot("30_shafts_morning", 700, "clear");
        style("SHAFTS=0\n");
        shot("30b_shafts_morning_off", 700, "clear");
        go(Biomes.PLAINS, 6, 8);
        style("FOG_COLOR=4\nFOG_DENSITY=2.0\n");
        shot("31_fog_purple", 6000, "clear");
        style("GROUND_MIST=3.0\nMIST_LEVEL=70\nFOG_COLOR=3\n");
        shot("32_ground_mist_white", 6000, "clear");
        style("FOG_DENSITY=0.0\nEDGE_FOG=false\n");
        shot("33_fog_off", 6000, "clear");

        style("");
        blendAndRainbow();
        winter();
        livingLight();
        depthViews();
        openAir();
        lightReach();
        cmd("execute in minecraft:the_nether run tp @a 0 80 0 0 10");
        wait(200);
        take("23_nether");
        cmd("execute in minecraft:the_end run tp @a 60 80 0 90 10");
        wait(200);
        take("24_end");
    }

    private void client(Runnable r) {
        mc().submit(r).join();
    }

    private void winter() {
        style("");
        go(Biomes.PLAINS, 3, 12);
        shot("50_plants_day", 6000, "clear");
        style("CHRISTMAS=true\n");
        shot("51_christmas_day", 6000, "clear");
        shot("52_christmas_rain", 6000, "rain");
        cmd("execute at @p run setblock ~3 ~-2 ~3 minecraft:torch");
        cmd("execute at @p run tp @p ~ ~ ~ 20 -25");
        shot("53_christmas_night", 18000, "clear");
        style("SHADOWS=false\nSHAFTS=0\nBLOOM=false\nBOUNCE_LIGHT=false\nHIGH_CLOUDS=false\nFULL_REFLECTIONS=false\nDETAILED_MIST=false\nWATER_DEPTH=false\nWET_GROUND=false\nRAIN_RIPPLES=false\nEYE_HALO=false\nSHADOW_SOFTNESS=0\nCAUSTICS=false\nAUTO_BRIGHTNESS=false\nWAVING_PLANTS=false\nCLOUDS=false\nWATER_WAVES=false\nHAND_LIGHT=false\nMOB_EYES=false\n");
        cmd("execute at @p run tp @p ~ ~ ~ 30 12");
        shot("54_potato_day", 6000, "clear");
        style("");
    }

    private void livingLight() {
        style("");
        go(Biomes.FOREST, 2, 0);
        cmd("execute at @p run tp @p ~ ~ ~ -90 -10");
        shot("60_beams_morning", 900, "clear");
        style("LIVING_SHAFTS=false\n");
        shot("61_beams_morning_old", 900, "clear");
        style("");
        go(Biomes.WARM_OCEAN, -4, -40);
        cmd("execute at @p run tp @p ~ ~ ~ -90 -55");
        shot("62_underwater_rays", 4000, "clear");
        style("LIVING_SHAFTS=false\n");
        shot("63_underwater_no_rays", 4000, "clear");
        style("");
    }

    private void depthViews() {
        style("VOL_FOG=2\nSSAO=2\n");
        go(Biomes.FOREST, 5, 8);
        cmd("execute at @p run tp @p ~ ~ ~ -90 8");
        shot("70_fog_ao_morning", 900, "clear");
        style("VOL_FOG=0\nSSAO=0\n");
        shot("71_neither_morning", 900, "clear");
        style("");
        shot("72_default_morning", 900, "clear");
        go(Biomes.PLAINS, 1, 25);
        cmd("execute at @p run fill ~2 ~-3 ~3 ~6 ~1 ~7 minecraft:stone_bricks hollow");
        cmd("execute at @p run tp @p ~ ~ ~ -35 20");
        style("SSAO=2\nVOL_FOG=0\n");
        shot("73_ao_on", 6000, "clear");
        style("SSAO=0\nVOL_FOG=0\n");
        shot("74_ao_off", 6000, "clear");
        style("");
    }

    /** The v5 views: far trees, shaded walls, water, clouds, materials, moon. */
    private void openAir() {
        String phone = "SHADOWS=false\nBLOOM=false\nBOUNCE_LIGHT=false\n";
        style("");
        go(Biomes.FOREST, 30, 12);
        cmd("execute at @p run tp @p ~ ~ ~ -90 12");
        shot("80_far_trees_sunward", 1500, "clear");
        style(phone);
        shot("81_far_trees_phone", 1500, "clear");
        cmd("execute at @p run tp @p ~ ~ ~ 90 12");
        shot("82_far_trees_away", 1500, "clear");

        // a platform high up, with a wall seen from its shaded side
        style(phone);
        go(Biomes.PLAINS, 40, 0);
        cmd("execute at @p run fill ~-6 ~-6 ~-10 ~24 ~-6 ~10 minecraft:stone");
        cmd("execute at @p run fill ~7 ~-5 ~-5 ~8 ~2 ~-1 minecraft:dark_oak_log");
        cmd("execute at @p run fill ~7 ~-5 ~0 ~8 ~2 ~5 minecraft:cobblestone");
        cmd("execute at @p run tp @p ~ ~-2 ~ -90 5");
        shot("83_shaded_wall", 3000, "clear");
        style(phone + "SHADE_LIGHT=0.0\n");
        shot("84_shaded_wall_off", 3000, "clear");

        // a pool with things standing behind it
        style("");
        cmd("execute at @p run fill ~5 ~-4 ~-9 ~22 ~4 ~9 minecraft:air");
        cmd("execute at @p run fill ~3 ~-4 ~-9 ~18 ~-4 ~9 minecraft:water");
        cmd("execute at @p run fill ~19 ~-4 ~-9 ~19 ~-1 ~9 minecraft:bricks");
        cmd("execute at @p run fill ~19 ~0 ~-7 ~19 ~4 ~-5 minecraft:red_concrete");
        cmd("execute at @p run fill ~19 ~0 ~-1 ~19 ~6 ~1 minecraft:quartz_block");
        cmd("execute at @p run fill ~19 ~0 ~5 ~19 ~3 ~7 minecraft:oak_leaves[persistent=true]");
        cmd("execute at @p run tp @p ~ ~ ~ -90 18");
        shot("85_water_reflect", 5000, "clear");
        style("WATER_REFLECT=false\n");
        shot("86_water_no_reflect", 5000, "clear");

        // materials
        style("");
        cmd("execute at @p run fill ~2 ~-5 ~-9 ~22 ~6 ~9 minecraft:air");
        String[] blocks = {"iron_block", "gold_block", "packed_ice", "polished_diorite", "amethyst_block", "sculk", "crying_obsidian", "oak_leaves[persistent=true]"};
        for (int i = 0; i < blocks.length; i++) {
            cmd("execute at @p run fill ~6 ~-5 ~" + (i * 2 - 8) + " ~6 ~-3 ~" + (i * 2 - 7) + " minecraft:" + blocks[i]);
        }
        cmd("execute at @p run tp @p ~ ~ ~ -90 22");
        shot("87_materials_evening", 11200, "clear");
        shot("88_materials_night", 18000, "clear");
        cmd("item replace entity @p weapon.mainhand with minecraft:soul_torch");
        shot("89_soul_torch_held", 18000, "clear");
        cmd("item replace entity @p weapon.mainhand with minecraft:air");

        // sky
        cmd("execute at @p run tp @p ~ ~8 ~ -90 -22");
        shot("90_clouds_blocky", 6000, "clear");
        style("CLOUD_STYLE=0\n");
        shot("91_clouds_soft", 6000, "clear");
        style("CLOUDS=false\nHIGH_CLOUDS=false\n");
        shot("92_moon_crescent", 72000 + 14500, "clear");
        style("");
        shot("93_clouds_sunset", 12500, "clear");
        go(Biomes.PLAINS, 18, 45);
        shot("94_cloud_shadows", 5000, "clear");
        style("CLOUD_SHADOWS=false\n");
        shot("95_cloud_shadows_off", 5000, "clear");
        style("");
    }

    /** Things that should catch light: particles, block entities, rain, the held item. */
    private void lightReach() {
        style("");
        go(Biomes.PLAINS, 30, 0);
        cmd("execute at @p run fill ~-4 ~-4 ~-8 ~12 ~-4 ~8 minecraft:stone");
        cmd("execute at @p run fill ~11 ~-3 ~-8 ~11 ~3 ~8 minecraft:deepslate_tiles");
        cmd("execute at @p run tp @p ~ ~ ~ -90 12");
        puff("96_particles_noon", 5000);
        cmd("item replace entity @p weapon.mainhand with minecraft:torch");
        puff("97_particles_torch_night", 18000);
        cmd("weather rain");
        wait(200);
        take("98_rain_torch_night");
        cmd("weather clear");
        cmd("item replace entity @p weapon.mainhand with minecraft:air");

        String[] things = {"chest[facing=west]", "oak_sign[rotation=4]", "white_banner[rotation=4]", "ender_chest[facing=west]", "skeleton_skull[rotation=4]"};
        for (int i = 0; i < things.length; i++) {
            cmd("execute at @p run setblock ~5 ~-3 ~" + (i * 2 - 4) + " minecraft:" + things[i]);
        }
        cmd("execute at @p run tp @p ~ ~-1 ~ -90 20");
        shot("99_block_entities", 5000, "clear");

        // the held item is only drawn outside spectator and with the screen overlay on
        cmd("gamemode creative @a");
        cmd("item replace entity @p weapon.mainhand with minecraft:quartz_block");
        client(() -> mc().options.hideGui = false);
        shot("100_hand_noon", 5000, "clear");
        client(() -> mc().options.hideGui = true);
        cmd("item replace entity @p weapon.mainhand with minecraft:air");
        cmd("gamemode spectator @a");
    }

    private void puff(String name, int time) {
        cmd("time set " + time);
        cmd("weather clear");
        wait(120);
        cmd("execute at @p run particle minecraft:campfire_cosy_smoke ~6 ~-2 ~-3 0.7 0.6 0.7 0 60 force");
        cmd("execute at @p run particle minecraft:poof ~5 ~-1 ~3 0.6 0.6 0.6 0 120 force");
        wait(4);
        take(name);
    }

    private void blendAndRainbow() {
        style("");
        go(Biomes.SNOWY_PLAINS, 5, 5);
        shot("40_blend_snow_storm", 6000, "thunder");
        hop(Biomes.DESERT, 5, 5);
        take("41_blend_just_arrived");
        wait(500);
        take("42_blend_finished");
        go(Biomes.PLAINS, 12, 0);
        cmd("execute at @p run tp @p ~ ~ ~ 90 -18");
        cmd("time set 1500");
        cmd("weather rain");
        wait(600);
        cmd("weather clear");
        wait(140);
        take("43_rainbow");
        wait(100);
    }

    private MinecraftServer server() {
        return mc().getSingleplayerServer();
    }

    private void cmd(String command) {
        MinecraftServer server = server();
        server.submit(() -> server.getCommands().performPrefixedCommand(server.createCommandSourceStack(), command)).join();
    }

    private long gameTime() {
        return mc().submit(() -> mc().level.getGameTime()).join();
    }

    /** Waits for game ticks, and then a few more frames. */
    private void wait(int ticks) {
        try {
            long end = gameTime() + ticks;
            long give = System.currentTimeMillis() + 120_000;
            while (gameTime() < end && System.currentTimeMillis() < give) Thread.sleep(250);
            for (int i = 0; i < 6; i++) {
                client(() -> {});
                Thread.sleep(400);
            }
        } catch (InterruptedException e) {
            throw new RuntimeException(e);
        }
    }

    private String lastStyle = "";

    /** Writes the shader's option file and reloads the pack. */
    private void style(String options) {
        lastStyle = options;
        client(() -> {
            try {
                Path dir = mc().gameDirectory.toPath().resolve("shaderpacks");
                Files.writeString(dir.resolve("Stillwatch.zip.txt"), options);
            } catch (IOException e) {
                throw new RuntimeException(e);
            }
            IrisApi.getInstance().getConfig().setShadersEnabledAndApply(false);
            IrisApi.getInstance().getConfig().setShadersEnabledAndApply(true);
            System.out.println("STILLWATCH-TEST: " + (IrisApi.getInstance().isShaderPackInUse() ? "shader pack in use" : "shader pack is NOT in use"));
        });
        wait(20);
    }

    /** Teleports, then reloads the pack so slow biome blending starts finished. */
    private void go(ResourceKey<Biome> biome, int height, int pitch) {
        hop(biome, height, pitch);
        style(lastStyle);
    }

    /** Teleports and leaves the shader running, so the blend can be seen. */
    private void hop(ResourceKey<Biome> biome, int height, int pitch) {
        cmd("execute in minecraft:overworld run tp @a 0 120 0");
        wait(10);
        MinecraftServer server = server();
        server.submit(() -> {
            ServerLevel level = server.overworld();
            var found = level.findClosestBiome3d(h -> h.is(biome), new BlockPos(0, 64, 0), 6400, 32, 64);
            if (found == null) {
                System.out.println("STILLWATCH-TEST: no biome " + biome);
                return;
            }
            BlockPos p = inside(level, found.getFirst(), biome);
            System.out.println("STILLWATCH-TEST: " + biome + " at " + p);
            level.getChunk(p.getX() >> 4, p.getZ() >> 4);
            int y = level.getHeight(Heightmap.Types.MOTION_BLOCKING, p.getX(), p.getZ());
            server.getCommands().performPrefixedCommand(server.createCommandSourceStack(),
                    "tp @a " + p.getX() + " " + (y + height) + " " + p.getZ() + " 30 " + pitch);
        }).join();
        wait(60);
        waitForChunks();
    }

    /** Moves away from the border of a biome so the view really shows it. */
    private BlockPos inside(ServerLevel level, BlockPos from, ResourceKey<Biome> biome) {
        BlockPos best = from;
        int bestScore = -1;
        for (int dx = -192; dx <= 192; dx += 32) {
            for (int dz = -192; dz <= 192; dz += 32) {
                BlockPos c = new BlockPos(from.getX() + dx, 70, from.getZ() + dz);
                int score = 0;
                for (int ox = -48; ox <= 48; ox += 24) {
                    for (int oz = -48; oz <= 48; oz += 24) {
                        if (level.getUncachedNoiseBiome((c.getX() + ox) >> 2, 17, (c.getZ() + oz) >> 2).is(biome)) score++;
                    }
                }
                if (level.getUncachedNoiseBiome(c.getX() >> 2, 17, c.getZ() >> 2).is(biome) && score > bestScore) {
                    bestScore = score;
                    best = c;
                }
            }
        }
        return best;
    }

    private void waitForChunks() {
        try {
            long give = System.currentTimeMillis() + 90_000;
            Thread.sleep(3000);
            while (!mc().submit(() -> mc().levelRenderer.hasRenderedAllSections()).join() && System.currentTimeMillis() < give) {
                Thread.sleep(1000);
            }
        } catch (InterruptedException e) {
            throw new RuntimeException(e);
        }
    }

    private void shot(String name, int time, String weather) {
        cmd("time set " + time);
        cmd("weather " + weather);
        wait(weather.equals("clear") ? 100 : 160);
        take(name);
    }

    private void take(String name) {
        AtomicBoolean done = new AtomicBoolean();
        client(() -> Screenshot.grab(mc().gameDirectory, name + ".png", mc().getMainRenderTarget(), 1, m -> done.set(true)));
        for (int i = 0; i < 60 && !done.get(); i++) {
            try {
                Thread.sleep(500);
            } catch (InterruptedException e) {
                throw new RuntimeException(e);
            }
        }
        System.out.println("STILLWATCH-TEST: took " + name);
    }
}

package stillwatch.test;

import net.fabricmc.fabric.api.client.gametest.v1.FabricClientGameTest;
import net.fabricmc.fabric.api.client.gametest.v1.context.ClientGameTestContext;
import net.fabricmc.fabric.api.client.gametest.v1.context.TestSingleplayerContext;
import net.irisshaders.iris.api.v0.IrisApi;
import net.minecraft.core.BlockPos;
import net.minecraft.resources.ResourceKey;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.level.biome.Biome;
import net.minecraft.world.level.biome.Biomes;
import net.minecraft.world.level.levelgen.Heightmap;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

public class Shots implements FabricClientGameTest {
    private ClientGameTestContext game;
    private TestSingleplayerContext world;

    @Override
    public void runTest(ClientGameTestContext context) {
        game = context;
        context.runOnClient(mc -> {
            mc.options.renderDistance().set(5);
            mc.options.simulationDistance().set(5);
        });
        try (TestSingleplayerContext sp = context.worldBuilder().setUseConsistentSettings(false)
                .adjustSettings(s -> s.setSeed("8675309")).create()) {
            world = sp;
            context.runOnClient(mc -> {
                mc.options.renderDistance().set(6);
                mc.options.hideGui = true;
            });
            cmd("gamerule advance_time false");
            cmd("gamerule advance_weather false");
            cmd("gamerule spawn_mobs false");
            cmd("gamemode spectator @a");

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
            cmd("execute in minecraft:the_nether run tp @a 0 80 0 0 10");
            wait(200);
            take("23_nether");
            cmd("execute in minecraft:the_end run tp @a 60 80 0 90 10");
            wait(200);
            take("24_end");
        }
    }

    private void cmd(String command) {
        world.getServer().runCommand(command);
    }

    private void wait(int ticks) {
        game.waitTicks(ticks);
    }

    /** Writes the shader's option file and reloads the pack. */
    private void style(String options) {
        game.runOnClient(mc -> {
            try {
                Path dir = mc.gameDirectory.toPath().resolve("shaderpacks");
                Files.writeString(dir.resolve("Stillwatch.zip.txt"), options);
            } catch (IOException e) {
                throw new RuntimeException(e);
            }
            IrisApi.getInstance().getConfig().setShadersEnabledAndApply(false);
            IrisApi.getInstance().getConfig().setShadersEnabledAndApply(true);
            if (!IrisApi.getInstance().isShaderPackInUse()) {
                System.out.println("STILLWATCH-TEST: shader pack is NOT in use");
            } else {
                System.out.println("STILLWATCH-TEST: shader pack in use");
            }
        });
        wait(20);
    }

    private void go(ResourceKey<Biome> biome, int height, int pitch) {
        cmd("execute in minecraft:overworld run tp @a 0 120 0");
        wait(20);
        world.getServer().runOnServer(server -> {
            ServerLevel level = server.overworld();
            var found = level.findClosestBiome3d(h -> h.is(biome), new BlockPos(0, 64, 0), 6400, 32, 64);
            if (found == null) {
                System.out.println("STILLWATCH-TEST: no biome " + biome);
                return;
            }
            BlockPos p = found.getFirst();
            level.getChunk(p.getX() >> 4, p.getZ() >> 4);
            int y = level.getHeight(Heightmap.Types.MOTION_BLOCKING, p.getX(), p.getZ());
            server.getCommands().performPrefixedCommand(server.createCommandSourceStack(),
                    "tp @a " + p.getX() + " " + (y + height) + " " + p.getZ() + " 30 " + pitch);
        });
        wait(40);
        world.getClientWorld().waitForChunksRender();
    }

    private void shot(String name, int time, String weather) {
        cmd("time set " + time);
        cmd("weather " + weather);
        wait(weather.equals("clear") ? 140 : 180);
        take(name);
    }

    private void take(String name) {
        game.takeScreenshot(name);
        System.out.println("STILLWATCH-TEST: took " + name);
    }
}

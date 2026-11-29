package dev.stillwatch.link;

import net.minecraft.client.Minecraft;
import net.minecraft.client.multiplayer.ClientLevel;
import net.minecraft.client.player.LocalPlayer;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Holder;
import net.minecraft.tags.BiomeTags;
import net.minecraft.world.level.biome.Biome;

/**
 * How much of each kind of biome is around the player, 0..1. Closer places count
 * more, so walking toward a biome raises its share little by little.
 */
public final class Nearby {
    private static final int STEP = 16;
    private static final int RINGS = 3; // 7 x 7 points, 48 blocks each way
    private static final int SNOW = 0, DRY = 1, SWAMP = 2, OCEAN = 3, LUSH = 4, KINDS = 5;

    private static final float[] target = new float[KINDS];
    private static final float[] shown = new float[KINDS];
    private static ClientLevel lastLevel;
    private static BlockPos lastPos = BlockPos.ZERO;
    private static boolean active;
    private static boolean logged;
    private static int age;

    public static float active() { return active ? 1.0f : 0.0f; }
    public static float snow() { return shown[SNOW]; }
    public static float dry() { return shown[DRY]; }
    public static float swamp() { return shown[SWAMP]; }
    public static float ocean() { return shown[OCEAN]; }
    public static float lush() { return shown[LUSH]; }

    static void tick() {
        Minecraft mc = Minecraft.getInstance();
        ClientLevel level = mc.level;
        LocalPlayer player = mc.player;
        if (level == null || player == null) {
            active = false;
            lastLevel = null;
            return;
        }
        BlockPos here = player.blockPosition();
        // a new world or a long teleport: jump straight there instead of fading
        boolean jump = level != lastLevel || here.distSqr(lastPos) > 128 * 128;
        lastLevel = level;
        lastPos = here;
        if (jump) age = 0;
        if (jump || age % 10 == 0) sample(level, here);
        // chunks arrive late after a jump, so keep snapping for a few seconds
        float k = age < 60 ? 1.0f : 0.04f; // otherwise about a 1 second half-life
        for (int i = 0; i < KINDS; i++) shown[i] += (target[i] - shown[i]) * k;
        age++;
        if (!logged && age == 100) {
            logged = true;
            StillwatchLink.LOG.info("Stillwatch Link sample: snow={} dry={} swamp={} ocean={} lush={}",
                    shown[SNOW], shown[DRY], shown[SWAMP], shown[OCEAN], shown[LUSH]);
        }
    }

    private static void sample(ClientLevel level, BlockPos here) {
        float[] sum = new float[KINDS];
        float total = 0.0f;
        int y = Math.max(here.getY(), level.getSeaLevel());
        BlockPos.MutableBlockPos p = new BlockPos.MutableBlockPos();
        for (int dx = -RINGS; dx <= RINGS; dx++) {
            for (int dz = -RINGS; dz <= RINGS; dz++) {
                p.set(here.getX() + dx * STEP, y, here.getZ() + dz * STEP);
                if (!level.hasChunk(p.getX() >> 4, p.getZ() >> 4)) continue;
                float weight = Math.max(0.0f, 1.0f - (float) Math.sqrt(dx * dx + dz * dz) / (RINGS + 1.0f));
                if (weight <= 0.0f) continue;
                total += weight;
                Holder<Biome> holder = level.getBiome(p);
                Biome biome = holder.value();
                Biome.Precipitation rain = biome.getPrecipitationAt(p);
                boolean swamp = rain == Biome.Precipitation.RAIN && holder.is(BiomeTags.HAS_CLOSER_WATER_FOG)
                        && !holder.is(BiomeTags.IS_JUNGLE);
                if (rain == Biome.Precipitation.SNOW) sum[SNOW] += weight;
                if (rain == Biome.Precipitation.NONE && biome.getBaseTemperature() > 0.9f) sum[DRY] += weight;
                if (swamp) sum[SWAMP] += weight;
                if (holder.is(BiomeTags.IS_OCEAN) || holder.is(BiomeTags.IS_BEACH)) sum[OCEAN] += weight;
                if (rain == Biome.Precipitation.RAIN && !swamp
                        && biome.getModifiedClimateSettings().downfall() > 0.85f) sum[LUSH] += weight;
            }
        }
        if (total <= 0.0f) return;
        for (int i = 0; i < KINDS; i++) target[i] = sum[i] / total;
        active = true;
    }

    private Nearby() {
    }
}

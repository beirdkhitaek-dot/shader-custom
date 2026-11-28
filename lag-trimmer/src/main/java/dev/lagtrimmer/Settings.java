package dev.lagtrimmer;

import net.minecraftforge.common.ForgeConfigSpec;

/** config/lagtrimmer-client.toml. Distances are in blocks. */
public final class Settings {
    public static final ForgeConfigSpec SPEC;
    public static final ForgeConfigSpec.IntValue PARTICLE_DISTANCE;
    public static final ForgeConfigSpec.IntValue PARTICLES_PER_TICK;
    public static final ForgeConfigSpec.IntValue OBJECT_DISTANCE;
    public static final ForgeConfigSpec.IntValue BLOCK_OBJECT_DISTANCE;

    static {
        ForgeConfigSpec.Builder b = new ForgeConfigSpec.Builder();
        PARTICLE_DISTANCE = b.comment("Particles farther than this are not shown")
                .defineInRange("particleDistance", 24, 4, 256);
        PARTICLES_PER_TICK = b.comment("Most new particles allowed each tick (20 ticks = 1 second)")
                .defineInRange("newParticlesPerTick", 60, 0, 10000);
        OBJECT_DISTANCE = b.comment("Vanilla animals, dropped items, XP, armor stands and frames farther than this are hidden")
                .defineInRange("animalAndItemDistance", 40, 8, 512);
        BLOCK_OBJECT_DISTANCE = b.comment("Vanilla chests, signs, banners, heads and similar farther than this are not drawn")
                .defineInRange("chestAndSignDistance", 32, 8, 256);
        SPEC = b.build();
    }

    private Settings() {}
}

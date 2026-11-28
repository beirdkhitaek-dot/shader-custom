package dev.lagtrimmer;

import net.minecraftforge.fml.ModLoadingContext;
import net.minecraftforge.fml.common.Mod;
import net.minecraftforge.fml.config.ModConfig;

@Mod("lagtrimmer")
public class LagTrimmer {
    public LagTrimmer() {
        ModLoadingContext.get().registerConfig(ModConfig.Type.CLIENT, Settings.SPEC);
    }
}

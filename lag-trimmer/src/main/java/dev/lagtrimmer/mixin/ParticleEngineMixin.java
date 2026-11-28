package dev.lagtrimmer.mixin;

import dev.lagtrimmer.Settings;
import dev.lagtrimmer.State;
import net.minecraft.client.Minecraft;
import net.minecraft.client.particle.Particle;
import net.minecraft.client.particle.ParticleEngine;
import net.minecraft.world.phys.Vec3;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(ParticleEngine.class)
public class ParticleEngineMixin {
    @Inject(method = "add", at = @At("HEAD"), cancellable = true, require = 0)
    private void lagtrimmer$limit(Particle particle, CallbackInfo ci) {
        State.hook("particles");
        // particles made by other mods are never touched
        if (!State.trimming || !particle.getClass().getName().startsWith("net.minecraft.")) return;
        Vec3 camera = Minecraft.getInstance().gameRenderer.getMainCamera().getPosition();
        double max = Settings.PARTICLE_DISTANCE.get();
        if (particle.getBoundingBox().getCenter().distanceToSqr(camera) > max * max
                || State.newParticles >= Settings.PARTICLES_PER_TICK.get()) {
            ci.cancel();
            return;
        }
        State.newParticles++;
    }
}

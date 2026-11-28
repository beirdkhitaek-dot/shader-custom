package dev.lagtrimmer.mixin;

import dev.lagtrimmer.Settings;
import dev.lagtrimmer.State;
import net.minecraft.client.renderer.culling.Frustum;
import net.minecraft.client.renderer.entity.EntityRenderDispatcher;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.ExperienceOrb;
import net.minecraft.world.entity.ambient.AmbientCreature;
import net.minecraft.world.entity.animal.Animal;
import net.minecraft.world.entity.animal.WaterAnimal;
import net.minecraft.world.entity.decoration.ArmorStand;
import net.minecraft.world.entity.decoration.HangingEntity;
import net.minecraft.world.entity.item.ItemEntity;
import net.minecraft.world.entity.monster.Enemy;
import net.minecraftforge.registries.ForgeRegistries;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(EntityRenderDispatcher.class)
public class EntityRenderDispatcherMixin {
    @Inject(method = "shouldRender", at = @At("RETURN"), cancellable = true, require = 0)
    private <E extends Entity> void lagtrimmer$trim(E entity, Frustum frustum, double camX, double camY, double camZ,
                                                    CallbackInfoReturnable<Boolean> cir) {
        State.hook("entities");
        if (!cir.getReturnValueZ()) return;
        ResourceLocation id = ForgeRegistries.ENTITY_TYPES.getKey(entity.getType());

        // Only harmless vanilla things. Monsters, players and every modded entity are always drawn.
        boolean harmless = id != null && id.getNamespace().equals("minecraft")
                && !(entity instanceof Enemy)
                // keep anything that looks deliberate: named, glowing, ridden, riding, hologram stands
                && !entity.hasCustomName() && !entity.isCurrentlyGlowing()
                && !entity.isVehicle() && !entity.isPassenger()
                && !(entity instanceof ArmorStand stand && stand.isMarker())
                && (entity instanceof ItemEntity || entity instanceof ExperienceOrb
                    || entity instanceof ArmorStand || entity instanceof HangingEntity
                    || entity instanceof Animal || entity instanceof WaterAnimal
                    || entity instanceof AmbientCreature);

        double max = Settings.OBJECT_DISTANCE.get();
        if (State.trimming && harmless && entity.distanceToSqr(camX, camY, camZ) > max * max) {
            State.trimmed++;
            cir.setReturnValue(false);
            return;
        }
        if (State.showCounter) {
            State.entities++;
            if (id != null) State.entityTypes.merge(id.toString(), 1, Integer::sum);
        }
    }
}

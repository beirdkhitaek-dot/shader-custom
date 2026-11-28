package dev.lagtrimmer.mixin;

import com.mojang.blaze3d.vertex.PoseStack;
import dev.lagtrimmer.Settings;
import dev.lagtrimmer.State;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.MultiBufferSource;
import net.minecraft.client.renderer.blockentity.BlockEntityRenderDispatcher;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.world.level.block.entity.BlockEntity;
import net.minecraft.world.level.block.entity.BlockEntityType;
import net.minecraft.world.phys.Vec3;
import net.minecraftforge.registries.ForgeRegistries;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(BlockEntityRenderDispatcher.class)
public class BlockEntityRenderDispatcherMixin {
    @Inject(method = "render", at = @At("HEAD"), cancellable = true)
    private <E extends BlockEntity> void lagtrimmer$trim(E be, float partialTick, PoseStack pose,
                                                         MultiBufferSource buffers, CallbackInfo ci) {
        ResourceLocation id = ForgeRegistries.BLOCK_ENTITY_TYPES.getKey(be.getType());
        boolean trimmable = id != null && id.getNamespace().equals("minecraft")
                && be.getType() != BlockEntityType.BEACON
                && be.getType() != BlockEntityType.END_GATEWAY
                && be.getType() != BlockEntityType.END_PORTAL;
        if (State.trimming && trimmable) {
            Vec3 camera = Minecraft.getInstance().gameRenderer.getMainCamera().getPosition();
            double max = Settings.BLOCK_OBJECT_DISTANCE.get();
            if (Vec3.atCenterOf(be.getBlockPos()).distanceToSqr(camera) > max * max) {
                State.trimmed++;
                ci.cancel();
                return;
            }
        }
        State.blockEntities++;
    }
}

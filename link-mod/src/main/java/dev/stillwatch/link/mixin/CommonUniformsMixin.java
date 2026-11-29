package dev.stillwatch.link.mixin;

import dev.stillwatch.link.Nearby;
import dev.stillwatch.link.StillwatchLink;
import net.irisshaders.iris.gl.uniform.FloatSupplier;
import net.irisshaders.iris.gl.uniform.UniformHolder;
import net.irisshaders.iris.gl.uniform.UniformUpdateFrequency;
import net.irisshaders.iris.shaderpack.IdMap;
import net.irisshaders.iris.shaderpack.properties.PackDirectives;
import net.irisshaders.iris.uniforms.CommonUniforms;
import net.irisshaders.iris.uniforms.FrameUpdateNotifier;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** Adds the mod's values to the list of things Oculus tells every shader. */
@Mixin(value = CommonUniforms.class, remap = false)
public abstract class CommonUniformsMixin {
    @Inject(method = "addNonDynamicUniforms", at = @At("TAIL"), remap = false)
    private static void stillwatchlink$add(UniformHolder uniforms, IdMap idMap, PackDirectives directives,
                                           FrameUpdateNotifier notifier, CallbackInfo ci) {
        UniformUpdateFrequency often = UniformUpdateFrequency.PER_FRAME;
        uniforms.uniform1f(often, "swlActive", (FloatSupplier) Nearby::active);
        uniforms.uniform1f(often, "swlSnow", (FloatSupplier) Nearby::snow);
        uniforms.uniform1f(often, "swlDry", (FloatSupplier) Nearby::dry);
        uniforms.uniform1f(often, "swlSwamp", (FloatSupplier) Nearby::swamp);
        uniforms.uniform1f(often, "swlOcean", (FloatSupplier) Nearby::ocean);
        uniforms.uniform1f(often, "swlLush", (FloatSupplier) Nearby::lush);
        StillwatchLink.LOG.info("Stillwatch Link uniforms added");
    }
}

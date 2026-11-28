package dev.lagtrimmer;

import com.mojang.blaze3d.platform.InputConstants;
import net.minecraft.client.KeyMapping;
import net.minecraft.client.Minecraft;
import net.minecraft.network.chat.Component;
import net.minecraftforge.api.distmarker.Dist;
import net.minecraftforge.client.event.RegisterKeyMappingsEvent;
import net.minecraftforge.client.event.RenderGuiEvent;
import net.minecraftforge.event.TickEvent;
import net.minecraftforge.eventbus.api.SubscribeEvent;
import net.minecraftforge.fml.common.Mod;
import org.lwjgl.glfw.GLFW;

import java.util.Map;

public final class ClientEvents {
    static final KeyMapping COUNTER = new KeyMapping("key.lagtrimmer.counter",
            InputConstants.Type.KEYSYM, GLFW.GLFW_KEY_F8, "key.categories.lagtrimmer");
    static final KeyMapping TOGGLE = new KeyMapping("key.lagtrimmer.toggle",
            InputConstants.Type.KEYSYM, GLFW.GLFW_KEY_F9, "key.categories.lagtrimmer");

    @Mod.EventBusSubscriber(modid = "lagtrimmer", value = Dist.CLIENT, bus = Mod.EventBusSubscriber.Bus.MOD)
    public static final class ModBus {
        @SubscribeEvent
        public static void keys(RegisterKeyMappingsEvent event) {
            event.register(COUNTER);
            event.register(TOGGLE);
        }
    }

    @Mod.EventBusSubscriber(modid = "lagtrimmer", value = Dist.CLIENT)
    public static final class GameBus {
        @SubscribeEvent
        public static void tick(TickEvent.ClientTickEvent event) {
            if (event.phase != TickEvent.Phase.START) return;
            State.newParticles = 0;
            while (COUNTER.consumeClick()) State.showCounter = !State.showCounter;
            while (TOGGLE.consumeClick()) {
                State.trimming = !State.trimming;
                Minecraft mc = Minecraft.getInstance();
                if (mc.player != null) {
                    mc.player.displayClientMessage(
                            Component.literal("Lag Trimmer: " + (State.trimming ? "ON" : "OFF")), true);
                }
            }
        }

        @SubscribeEvent
        public static void hud(RenderGuiEvent.Post event) {
            Minecraft mc = Minecraft.getInstance();
            if (State.showCounter && !mc.options.renderDebug) {
                int y = 4;
                y = line(event, "FPS " + mc.getFps() + (State.trimming ? "  trim ON" : "  trim OFF"), y);
                y = line(event, "Mobs and objects drawn: " + State.entities, y);
                y = line(event, "Chests, signs etc: " + State.blockEntities, y);
                y = line(event, "Particles: " + mc.particleEngine.countParticles(), y);
                y = line(event, "Hidden this frame: " + State.trimmed, y);
                var top = State.entityTypes.entrySet().stream()
                        .sorted(Map.Entry.<String, Integer>comparingByValue().reversed())
                        .limit(3).toList();
                for (var e : top) y = line(event, "  " + e.getValue() + " x " + e.getKey(), y);
            }
        }

        @SubscribeEvent
        public static void frame(TickEvent.RenderTickEvent event) {
            if (event.phase == TickEvent.Phase.START) State.endFrame();
        }

        private static int line(RenderGuiEvent.Post event, String text, int y) {
            event.getGuiGraphics().drawString(Minecraft.getInstance().font, text, 4, y, 0xFFFFFF);
            return y + 10;
        }
    }

    private ClientEvents() {}
}

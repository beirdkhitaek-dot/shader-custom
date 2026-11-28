package dev.lagtrimmer;

import java.util.HashMap;
import java.util.Map;

/** Shared between the mixins and the on-screen counter. */
public final class State {
    public static boolean trimming = true;
    public static boolean showCounter = false;

    public static int newParticles;
    public static int entities;
    public static int blockEntities;
    public static int trimmed;
    public static final Map<String, Integer> entityTypes = new HashMap<>();

    public static void endFrame() {
        entities = 0;
        blockEntities = 0;
        trimmed = 0;
        entityTypes.clear();
    }

    private State() {}
}

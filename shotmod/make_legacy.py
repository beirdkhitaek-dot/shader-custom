"""Turns the 1.21.11 test mod into a 1.20.1 one, with a shorter list of views."""
import pathlib, re, sys

root = pathlib.Path(sys.argv[1])
j = root / 'src/main/java/stillwatch/test/Shots.java'
t = j.read_text()

def sub(old, new):
    global t
    assert old in t, old
    t = t.replace(old, new)

sub('mc().getMainRenderTarget(), 1, m ->', 'mc().getMainRenderTarget(), m ->')
sub('hasRenderedAllSections()', 'hasRenderedAllChunks()')
start = t.index('        cmd("gamerule advance_time false");')
end = t.index('    private void client(Runnable r)')
body = '''        cmd("gamerule doDaylightCycle false");
        cmd("gamerule doWeatherCycle false");
        cmd("gamerule doMobSpawning false");
        cmd("gamemode spectator @a");
        if (System.getenv("STILLWATCH_QUICK") != null) {
            lightReach();
            return;
        }
        style("");
        go(Biomes.PLAINS, 6, 8);
        shot("01_plains_noon", 6000, "clear");
        shot("02_plains_rain", 6000, "rain");
        go(Biomes.SNOWY_PLAINS, 5, 5);
        shot("03_snow_clear", 6000, "clear");
        shot("04_snow_blizzard", 6000, "thunder");
        go(Biomes.DESERT, 5, 5);
        shot("05_desert_clear", 6000, "clear");
        shot("06_desert_sandstorm", 6000, "thunder");
        go(Biomes.JUNGLE, 10, 15);
        shot("07_jungle_rain", 6000, "rain");
        go(Biomes.SWAMP, 5, 10);
        shot("08_swamp_rain", 6000, "rain");
        style("SHADOWS=false\\nBLOOM=false\\nWATER_DEPTH=false\\nWEATHER_STRENGTH=1.5\\nFOG_DENSITY=0.75\\n");
        go(Biomes.SNOWY_TAIGA, 2, 0);
        shot("09_your_settings_blizzard", 6000, "thunder");
        blendAndRainbow();
        winter();
        livingLight();
        depthViews();
        openAir();
        lightReach();
    }

'''
t = t[:start] + body + t[end:]
j.write_text(t)

b = root / 'build.gradle'
s = b.read_text().replace('minecraft:1.21.11', 'minecraft:1.20.1').replace('options.release = 21', 'options.release = 17')
s = s.replace("jvmArgs.add('-Xmx3G')", "jvmArgs.add('-Xmx3G')\n    jvmArgs.add('-Dsodium.checks.issue2561=false')")
b.write_text(s)

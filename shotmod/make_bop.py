"""On top of make_legacy.py: look at Biomes O' Plenty biomes instead."""
import pathlib, sys

root = pathlib.Path(sys.argv[1])
j = root / 'src/main/java/stillwatch/test/Shots.java'
t = j.read_text()
start = t.index('        go(Biomes.PLAINS, 6, 8);')
end = t.index('    private void client(Runnable r)')
views = '''        int n = 1;
        for (String name : new String[] {"snowy_coniferous_forest", "snowy_maple_woods", "snowy_fir_clearing", "wasteland", "bayou"}) {
            ResourceKey<Biome> key = ResourceKey.create(net.minecraft.core.registries.Registries.BIOME,
                    new net.minecraft.resources.ResourceLocation("biomesoplenty", name));
            go(key, 5, 10);
            shot(n + "a_" + name + "_clear", 6000, "clear");
            shot(n + "b_" + name + "_storm", 6000, "thunder");
            n++;
        }
        System.out.println("STILLWATCH-TEST: mod biomes done");
    }

'''
t = t[:start] + views + t[end:]
j.write_text(t)
b = root / 'build.gradle'
s = b.read_text().replace('dependencies {\n', 'dependencies {\n' + ''.join(
    f'    productionRuntimeMods "maven.modrinth:{slug}:${{{key}}}"\n' for slug, key in
    (('biomes-o-plenty', 'bop_version'), ('glitchcore', 'gc_version'), ('terrablender', 'tb_version'), ('fabric-api', 'fapi_version'))), 1)
b.write_text(s)

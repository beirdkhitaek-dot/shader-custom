#!/usr/bin/env python3
"""Builds the other packs from the Stillwatch source (stillwatch/shaders).
   halcyon/          Stillwatch engine, Natural look only (no horror styles, no eyes)
   stillwatch-ultra/ Ultra Light Stillwatch (keeps the three styles)
   halcyon-ultra/    Ultra Light Halcyon
Run from the repo root:  python3 tools/make_packs.py <version stillwatch> <version halcyon>"""
import pathlib, re, shutil, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'stillwatch' / 'shaders'
ULTRA = ROOT / 'tools' / 'ultra_src'
SW_VER = sys.argv[1] if len(sys.argv) > 1 else 'v5.1.0-beta1'
HC_VER = sys.argv[2] if len(sys.argv) > 2 else 'v2.0.0-beta1'

def rd(p): return p.read_text()
def wr(p, s): p.parent.mkdir(parents=True, exist_ok=True); p.write_text(s)

def fresh(name):
    out = ROOT / name / 'shaders'
    if (ROOT / name).exists(): shutil.rmtree(ROOT / name)
    shutil.copytree(SRC, out)
    return out

def strip_tokens(text, tokens):
    for t in tokens:
        text = re.sub(rf'(?<![\w])!?{t}(?![\w])', '', text)
    return re.sub(r'[ \t]+', ' ', text).replace(' \n', '\n')

HORROR_ONLY = ['MOB_EYES', 'EYE_FOG', 'EYE_HALO', 'BLOOD_MOON']

def make_natural(out, name, ver):
    """fix the look to Natural and take the horror-only options out of the menus"""
    s = rd(out / 'lib/settings.glsl')
    s = re.sub(r'^#define STYLE 0 // \[0 1 2\]', '#define STYLE 0', s, flags=re.M)
    for t in HORROR_ONLY:
        s = re.sub(rf'^#define {t}$', f'//#define {t}', s, flags=re.M)
    s = re.sub(r'^# ?Stillwatch', name, s)
    s = s.replace('Stillwatch v5.0.1-beta1', f'{name} {ver}')
    wr(out / 'lib/settings.glsl', s)
    p = rd(out / 'shaders.properties')
    p = re.sub(r'^# Stillwatch.*$', f'# {name} {ver} (own code, MIT)', p, count=1, flags=re.M)
    p = p.replace(' STYLE CHRISTMAS ', ' CHRISTMAS ').replace(' [Horror]', '').replace(' [Eyes]', '')
    p = re.sub(r'^screen\.(Horror|Eyes)=.*\n', '', p, flags=re.M)
    p = strip_tokens(re.sub(r'^(sliders|profile\.\w+)=.*$', lambda m: m.group(0), p, flags=re.M), []) 
    p = re.sub(r'^(sliders|profile\.\w+)=.*$', lambda m: strip_tokens(m.group(0), HORROR_ONLY + ['THEME_STRENGTH','THEME_RED','THEME_GREEN','THEME_BLUE','INSANITY','GRAIN','EYE_STRENGTH']) if True else m.group(0), p, flags=re.M)
    wr(out / 'shaders.properties', p)

def make_ultra(out, name, ver, styles):
    # remove every heavy pass
    for d in [out] + [x for x in out.iterdir() if x.is_dir() and x.name.startswith('world')]:
        for stem in ('deferred', 'composite', 'final', 'shadow'):
            for ext in ('fsh', 'vsh'):
                (d / f'{stem}.{ext}').unlink(missing_ok=True)
        for ext in ('fsh', 'vsh'):
            txt = rd(ULTRA / f'lib/clouds.{ext}.glsl')
            wr(d / f'gbuffers_clouds.{ext}', '#version 120\n#include "/lib/clouds.%s.glsl"\n' % ext)
            wr(d / f'gbuffers_weather.{ext}', '#version 120\n#include "/lib/clouds.%s.glsl"\n' % ext)
            f = d / f'gbuffers_{ "entities" if False else "spidereyes"}.{ext}'
        for f in d.glob('gbuffers_*.fsh'):
            wr(f, rd(f).replace('/* DRAWBUFFERS:02 */', '/* DRAWBUFFERS:0 */'))
    for lib in ('composite', 'deferred', 'final', 'sky', 'shadowdistort', 'weather.fsh', 'weather.vsh'):
        (out / 'lib' / f'{lib}.glsl').unlink(missing_ok=True)
    for n in ('lit.fsh', 'lit.vsh', 'skybasic.fsh', 'clouds.fsh', 'clouds.vsh'):
        shutil.copy(ULTRA / f'lib/{n}.glsl', out / f'lib/{n}.glsl')
    # settings: the heavy options are off, and the menu is short
    s = rd(out / 'lib/settings.glsl')
    keep = {'WAVING_PLANTS', 'WATER_WAVES', 'HAND_LIGHT'}
    def off(m):
        return m.group(0) if m.group(1) in keep else '//' + m.group(0)
    s = re.sub(r'^#define (\w+)$', off, s, flags=re.M)
    for k in ('VOL_FOG', 'SSAO', 'SHAFTS'):
        s = re.sub(rf'^#define {k} \d', f'#define {k} 0', s, flags=re.M)
    if not styles:
        s = re.sub(r'^#define STYLE 0 // \[0 1 2\]', '#define STYLE 0', s, flags=re.M)
    s = s.replace('Stillwatch v5.0.1-beta1', f'{name} {ver}')
    s = s.replace('#define SKY_SOURCE 0 // [0 1]', '#define SKY_SOURCE 0 // [0 1]\n#define ULTRA')
    wr(out / 'lib/settings.glsl', s)
    # properties
    head = f'# {name} {ver}: tiny pack, no extra passes (own code, MIT)\niris.features.optional=BLOCK_EMISSION_ATTRIBUTE\n\n'
    top = 'STYLE HORROR_THEME THEME_STRENGTH ' if styles else ''
    scr = f'screen={top}[Light] [Fog] [Extras]\n'
    scr += 'screen.Light=BRIGHTNESS TORCH_STRENGTH TORCH_WARMTH HAND_LIGHT\n'
    scr += 'screen.Fog=FOG_DENSITY UNDERWATER_FOG\n'
    scr += 'screen.Extras=WAVING_PLANTS WIND WATER_WAVES WAVE_HEIGHT\n'
    scr += 'sliders=BRIGHTNESS TORCH_STRENGTH TORCH_WARMTH FOG_DENSITY UNDERWATER_FOG WIND WAVE_HEIGHT THEME_STRENGTH\n\n'
    old = rd(SRC / 'shaders.properties')
    uni = ''.join(l + '\n' for l in old.splitlines() if l.startswith('uniform.float.in') or l.startswith('# biome_precipitation') or l.startswith('# which biome'))
    wr(out / 'shaders.properties', head + scr + uni)
    # menu text comes from the lang file; the lang file keeps names for the removed options, which is harmless
    for dp in ('block.properties', 'entity.properties', 'item.properties', 'dimension.properties'):
        pass

READMES = {
 'halcyon': ('Halcyon', HC_VER, '''The main everyday shader. One calm, natural look: clear sky, soft fog, living water, swaying plants, weather that follows the biome. It runs on the same engine as Stillwatch but has no horror styles.

Want something scarier? Use Stillwatch. Want it lighter? Use Halcyon Ultra Light.'''),
 'halcyon-ultra': ('Halcyon Ultra Light', HC_VER, '''The lightest Halcyon: no shadows, no post effects, no extra passes. Fog, sky, torch light, waving plants and simple water are all worked out per vertex. The vanilla sun, moon and clouds are used.'''),
 'stillwatch-ultra': ('Stillwatch Ultra Light', SW_VER, '''The lightest Stillwatch: no shadows, no post effects, no extra passes. Keeps the three styles (Natural, Horror, Cinematic) as simple colour looks. Use the full Stillwatch for fog volumes, eyes, shafts and the rest.'''),
}
def write_docs():
    for d, (name, ver, text) in READMES.items():
        shutil.copy(ROOT / 'stillwatch' / 'LICENSE', ROOT / d / 'LICENSE')
        wr(ROOT / d / 'README.md', f'# {name} {ver}\n\n{text}\n\nInstall: put the zip in your shaderpacks folder, then pick it in Video Settings > Shader Packs (Iris, or Oculus on Forge).\nOptions are in Shader Pack Settings. Everything is my own code, MIT licensed.\n')

if __name__ == '__main__':
    out = fresh('halcyon');            make_natural(out, 'Halcyon', HC_VER)
    out = fresh('halcyon-ultra');      make_natural(out, 'Halcyon', HC_VER); make_ultra(out, 'Halcyon Ultra Light', HC_VER, False)
    out = fresh('stillwatch-ultra');   make_ultra(out, 'Stillwatch Ultra Light', SW_VER, True)
    write_docs()
    print('built halcyon, halcyon-ultra, stillwatch-ultra')

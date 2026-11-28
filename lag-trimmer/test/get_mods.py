"""Download test mods for Forge 1.20.1 from Modrinth, with their required dependencies."""
import json, sys, urllib.parse, urllib.request

WANT = ["embeddium", "oculus", "modernfix", "ferrite-core", "entityculling", "immediatelyfast",
        "particle-core", "timeless-and-classics-zero", "the-man-from-the-fog", "biomes-o-plenty"]
OUT = sys.argv[1]

def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "lagtrimmer-ci"}))

def api(path):
    return json.load(get("https://api.modrinth.com/v2/" + path))

done = set()

def fetch(project, label):
    q = urllib.parse.urlencode({"loaders": '["forge"]', "game_versions": '["1.20.1"]'})
    try:
        versions = api(f"project/{project}/version?{q}")
    except Exception as e:
        print(f"MISSING {label}: {e}")
        return
    if not versions:
        print(f"MISSING {label}: no Forge 1.20.1 file")
        return
    v = next((v for v in versions if v["version_type"] == "release"), versions[0])
    if v["project_id"] in done:
        return
    done.add(v["project_id"])
    f = next((f for f in v["files"] if f["primary"]), v["files"][0])
    with open(f"{OUT}/{f['filename']}", "wb") as out:
        out.write(get(f["url"]).read())
    print("GOT", f["filename"])
    for d in v["dependencies"]:
        if d["dependency_type"] == "required" and d.get("project_id"):
            fetch(d["project_id"], "dependency of " + label)

for slug in WANT:
    fetch(slug, slug)

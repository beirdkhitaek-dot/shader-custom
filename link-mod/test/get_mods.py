import json, sys, urllib.parse, urllib.request

def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'stillwatch-link-test'}))

def fetch(slug, wanted):
    query = urllib.parse.urlencode({'game_versions': '["1.20.1"]', 'loaders': '["forge"]'})
    versions = json.load(get(f'https://api.modrinth.com/v2/project/{slug}/version?{query}'))
    versions.sort(key=lambda v: v['date_published'], reverse=True)
    pick = next((v for v in versions if wanted in v['version_number']), None)
    if pick is None:
        raise SystemExit(f'{slug}: no {wanted}; have {[v["version_number"] for v in versions][:10]}')
    f = next((f for f in pick['files'] if f['primary']), pick['files'][0])
    open(f'{sys.argv[1]}/{f["filename"]}', 'wb').write(get(f['url']).read())
    print(slug, pick['version_number'], f['filename'])

fetch('oculus', '1.8.0')
fetch('embeddium', '0.3.31')

from __future__ import annotations
import hashlib
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
parity=root/'Parity'
resources=root/'App'/'Resources'
manifest=json.loads((parity/'live-2.6-title-elements.json').read_text())
codex=json.loads((parity/'live-2.6-codex.json').read_text())
packaged=json.loads((resources/'title-crabs.json').read_text())
assert len(manifest['elements'])==29
menu=[x['label'] for x in manifest['elements'] if x['id'] in {'home.new-adventure','home.multiplayer','home.account','home.codex','home.preload','home.settings'}]
assert menu==['新的冒险','多人游戏','账号','螃蟹图鉴','预载游戏','设置']
assert codex['count']==52
assert packaged['count']==52 and len(packaged['entries'])==52
assert [x['id'] for x in packaged['entries']]==[x['id'] for x in codex['entries']]
assert all((resources/x['asset']).is_file() for x in packaged['entries'])
assert all(hashlib.sha256((resources/x['asset']).read_bytes()).hexdigest()==x['sha256'] for x in packaged['entries'])
assert len({x['id'] for x in packaged['entries']})==52
print('live 2.6 title controls, 52 codex entries, source order and artwork hashes verified')

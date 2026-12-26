import json,subprocess,sys,tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
data=json.loads((root/'GameData/rattle-content.json').read_text())
assert data['upstreamCommit']=='f0b230de1929520aff5f9ed4a2a231f0dcc32eea'
assert data['counts']=={'strings':88,'cards':16,'crabs':24,'awards':12,'scenes':8,'enemies':3}
assert len(data['cardToCrab'])==16
scenes={x['id']:x for x in data['scenes']}
enemies={x['id'] for x in data['enemies']}
crabs={x['id'] for x in data['crabs']}
for card in data['cards']:
  assert card['id'] in data['cardToCrab']
  assert data['cardToCrab'][card['id']] in crabs
  assert all(0<=card[k]<=255 for k in ['cost','damage','block','heal','draw'])
for scene in data['scenes']:
  assert scene['lines']
  assert not scene['next'] or scene['next'] in scenes
  assert not scene['enemy'] or scene['enemy'] in enemies
  for line in scene['lines']:assert all(k in line for k in ['who','text','text_hant','text_en'])
for string in data['strings']:
  assert all(string.get(k) for k in ['key','zh_hans','zh_hant','en'])
for enemy in data['enemies']:assert enemy['moves']
with tempfile.TemporaryDirectory() as tmp:
  generated=Path(tmp)/'content.h'
  subprocess.run([sys.executable,str(root/'scripts/generate_rattle_header.py'),str(root/'GameData/rattle-content.json'),str(generated)],check=True,capture_output=True)
  assert generated.read_bytes()==(root/'App/Sources/RattleContent.generated.h').read_bytes()
print('Rattle content schemas, links, translations and generated C tables verified')

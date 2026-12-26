import json,subprocess,sys,tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
source=root/'GameData/original-reference'
data=json.loads((root/'App/Resources/original-catalog.json').read_text())
counts=data['counts']
assert counts=={'cards':335,'cardsWithEffect':271,'crabs':140,'scenes':129,'achievements':17,'strings':7877,'flags':4}
assert data['sourceCommit']=='f0b230de1929520aff5f9ed4a2a231f0dcc32eea'
for name in ['cards','crabs','scenes','achievements','strings']:
  assert len(data[name])==counts[name]
  assert data['sourceHashes'][name]
assert len(data['flags']['brushes'])==counts['flags']
assert data['sourceHashes']['flags']
assert all(isinstance(x.get('play'),str) for x in data['cards'].values() if 'play' in x)
assert all(isinstance(x.get('lines'),list) for x in data['scenes'])
with tempfile.TemporaryDirectory() as tmp:
  output=Path(tmp)/'catalog.json'
  subprocess.run([sys.executable,str(root/'scripts/build_original_catalog.py'),str(source),str(output)],check=True,capture_output=True)
  assert output.read_bytes()==(root/'App/Resources/original-catalog.json').read_bytes()
print('Full original catalog source counts, hashes and deterministic rebuild verified')

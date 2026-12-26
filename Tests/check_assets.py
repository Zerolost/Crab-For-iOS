from pathlib import Path
import hashlib,plistlib
root=Path(__file__).resolve().parents[1]
manifest=plistlib.loads((root/'App/Resources/assets.plist').read_bytes())
assert len(manifest)>=7
for name,item in manifest.items():
  assert name in {'ferris','bash','android','angular','archlinux','cloudflare','bsod','react','php','cplusplus'}
  assert len(item['hash'])==32
  assert 'f0b230de1929520aff5f9ed4a2a231f0dcc32eea' in item['url']
  path=root/'App/Resources'/f'{name}.webp'
  if path.exists():assert hashlib.sha256(path.read_bytes()).digest()==item['hash']
print('asset manifest and bundled image hashes verified')

from __future__ import annotations
import json
from pathlib import Path
from typing import Any

root: Path = Path(__file__).resolve().parents[1]
manifest: dict[str, Any] = json.loads((root / 'App/Resources/native-content-manifest.json').read_text())
expected: dict[str, int] = {
  'files':1464,
  'bytes':231806186,
  'catalogDataFiles':6,
  'packIndexFiles':1,
  'mediaFiles':287,
  'modelFiles':199,
  'sceneAssetFiles':957,
  'fontFiles':8,
  'environmentFiles':6,
  'encryptedPacksExcluded':440
}
assert manifest['payloadComplete'] is True
assert manifest['runtimeParityVerified'] is False
assert manifest['counts'] == expected
assert manifest['contentPolicy']['mediaLocalCopiesPresent'] is True
assert manifest['contentPolicy']['mediaRemoteRightsVerified'] is False
assert manifest['contentPolicy']['encryptedPacksRequiredForNativeRuntime'] is False
assert manifest['source']['remoteDeliveryAuthorized'] is False
assert manifest['source']['remoteMediaRightsVerified'] is False
assert manifest['transport']['enabled'] is False
assert any('live table counts differ: cards 271/335' in blocker for blocker in manifest['completionBlockers'])
assert any('267 live paths are missing and 11 pinned-snapshot paths are stale' in blocker for blocker in manifest['completionBlockers'])
keys: set[str] = {entry['path'] for entry in manifest['files']}
assert len(keys) == 1464
for entry in manifest['files']:
  path: str = entry['path']
  assert not path.startswith('/')
  assert '..' not in Path(path).parts
  assert entry['remoteURL'] == manifest['transport']['urlPrefix'] + path
  assert entry['role'] in {'catalog-data','pack-index','audio-video','model-data','scene-asset','font','image-environment'}
assert 'original/packs/index-ffb0a4d1a1.json' in keys
assert any(path.startswith('original/assets/music/') for path in keys)
assert not any(path.endswith('.pak') for path in keys)
legacy_generator: str = (root / 'scripts/generate_native_content_manifest.py').read_text()
assert "OUTPUT: Path = ROOT / 'Parity/legacy-nonmedia-content-audit.json'" in legacy_generator
assert "OUTPUT: Path = ROOT / 'App/Resources/native-content-manifest.json'" not in legacy_generator
print('full closure inventory: complete local non-encrypted loose-tree allowlist with media tracked; remote delivery remains blocked by rights and runtime parity')

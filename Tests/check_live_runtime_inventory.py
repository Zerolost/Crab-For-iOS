from __future__ import annotations
import hashlib
import json
from pathlib import Path
from typing import Any

root: Path = Path(__file__).resolve().parents[1]
path: Path = root / 'Parity/live-runtime-inventory.json'
manifest: dict[str,Any] = json.loads(path.read_text(encoding='utf-8'))
items: list[dict[str,Any]] = manifest['items']
expected: dict[str,int] = {
  'battle-event':9,
  'run-state-field':26,
  'run-flag':17,
  'save-key':12,
  'cloud-key':1,
  'backup-key':1,
  'ui-component':51,
  'storage-key':2,
  'api-route-template':3,
  'run-mode':8
}
assert manifest['kind']=='partial-live-runtime-literal-inventory'
assert manifest['source']['path']=='source/live-2.6/game.js'
assert manifest['source']['sha256']=='2422eaf118ec439acdc531418da7818b08187fa9b0c2876fd47e68d7586b273b'
assert manifest['inventoryScope']['completeInventory'] is False
assert manifest['counts']['items']==130==len(items)
assert manifest['counts']['byKind']==expected
assert manifest['statusCounts']=={'not-ported':len(items)}
assert len({row['key'] for row in items})==len(items)
for row in items:
  source_span: str = str(row['sourceSpan'])
  encoded: bytes = source_span.encode('utf-8')
  assert row['sourceByteLength']==len(encoded)
  assert hashlib.sha256(encoded).hexdigest()==row['sourceSpanSha256']
  assert row['status']=='not-ported' and row['nativeRuntimeEvidence'] is None
assert {'battle-event:start','battle-event:ready','battle-event:wave','battle-event:phase2','battle-event:win','battle-event:lose','battle-event:summon','battle-event:intent','battle-event:die'} <= {row['key'] for row in items}
assert {'save-key:crab-save','save-key:crab-meta','cloud-key:crab-cloud','backup-key:crab-backup'} <= {row['key'] for row in items}
assert {'run-mode:one','run-mode:two','run-mode:three','run-mode:ops','run-mode:dark','run-mode:dark0','run-mode:hard','run-mode:loop'} <= {row['key'] for row in items}
print('live runtime literal inventory: 130 hash-checked source rows across 10 families; exhaustive transitions and outcomes remain open')

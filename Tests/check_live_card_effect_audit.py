from __future__ import annotations
import hashlib
import json
from pathlib import Path
from typing import Any

root: Path = Path(__file__).resolve().parents[1]
audit_path: Path = root / 'Parity/full-native-parity/card-effect-audit.json'
manifest_path: Path = root / 'Parity/live-2.6-item-manifest.json'
audit: dict[str, Any] = json.loads(audit_path.read_text())
manifest: dict[str, Any] = json.loads(manifest_path.read_text())
manifest_hash: str = hashlib.sha256(manifest_path.read_bytes()).hexdigest()
assert len(audit['source']['sha256']) == 64
assert audit['generatedPerIdManifest']['sha256'] == manifest_hash
assert audit['counts']['sourceCards'] == 271 == audit['counts']['manifestCards'] == len(audit['cards'])
assert audit['counts']['allIdsCovered'] is True
assert not audit['counts']['missingIds'] and not audit['counts']['extraManifestIds']
assert audit['counts']['deduplicatedPatterns'] == 202 == len(audit['patterns'])
assert audit['counts']['operationFamilies'] == 69 == len(audit['operationCounts'])
assert audit['counts']['cardsWithUnresolvedHelperCalls'] == 6
assert audit['counts']['cardsWithUnresolvedDynamicSemantics'] == 47
assert audit['counts']['cardsWithNoObservedCalls'] == 1
assert audit['counts']['statusCounts'] == {'not-ported':271}
card_rows: dict[str, dict[str, Any]] = {row['id']:row for row in audit['cards']}
manifest_rows: dict[str, dict[str, Any]] = {row['id']:row for row in manifest['items'] if row['kind']=='live-card-definition'}
assert set(card_rows) == set(manifest_rows) and len(card_rows) == 271
for card_id, manifest_row in manifest_rows.items():
  record: dict[str, Any] = manifest_row['record']
  encoded: bytes = json.dumps(record,ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()
  row: dict[str, Any] = card_rows[card_id]
  play_hash: str = hashlib.sha256(str(record['play']).encode()).hexdigest()
  assert row['recordSha256'] == hashlib.sha256(encoded).hexdigest()
  assert row['playSha256'] == play_hash
  assert manifest_row['recordSha256'] == row['recordSha256']
  assert manifest_row['playSourceSha256'] == row['playSha256']
  assert row['status']=='not-ported'
assert len(audit['missingTestOracleGaps']) == 9
assert {row['gap'] for row in audit['missingTestOracleGaps']} == {'target','repeats','order','passive','RNG','readback','cancel','death','multiplayer'}
print('live cards: 271 record/play hashes and IDs match source, operation families and reverse indexes cover the source, all remain not-ported, 9 replay-oracle gaps remain')

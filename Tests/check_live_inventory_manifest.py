from __future__ import annotations
import hashlib
import json
from pathlib import Path
from typing import Any

root: Path = Path(__file__).resolve().parents[1]
parity: Path = root / 'Parity'
manifest_path: Path = parity / 'live-2.6-item-manifest.json'
manifest: dict[str, Any] = json.loads(manifest_path.read_text())
counts: dict[str, int] = manifest['counts']
items: list[dict[str, Any]] = manifest['items']
assert manifest['sourceBaseline']['bundleSha256'] == '2422eaf118ec439acdc531418da7818b08187fa9b0c2876fd47e68d7586b273b'
assert counts['liveCodexRecords'] == 114
assert counts['liveAchievementRecords'] == 61
assert counts['liveSceneRecords'] == 102
assert counts['liveDialogueLines'] == 458
assert counts['liveSceneCastRecords'] == 57
assert counts['liveDialogueActionFields'] == 156
assert counts['liveCardRecords'] == 271
assert counts['liveCrabEntityRecords'] == 118
assert counts['liveStringEntries'] == 1970
assert counts['liveFlagGroups'] == 4
assert counts['livePackRows'] == 467
assert counts['uniqueAssetPaths'] == 1713
assert counts['items'] == 5612 == len(items)
assert len({row['key'] for row in items}) == len(items)
assert manifest['inventoryScope']['completeInventory'] is False
expected_title_ids: set[str] = {'window.project-name','window.brand-icon','window.main-menu','window.new-adventure','window.codex','window.settings','window.minimize','window.close','rail.folder','rail.todo','home.title','home.new-adventure','home.multiplayer','home.account','home.codex','home.preload','home.settings','home.crab-carousel','rail.notifications','home.download-route-toast','home.download-route-toast.close','home.download-route-toast.change','footer.publisher','footer.privacy','footer.terms','footer.community','footer.online','footer.achievements','footer.commercial-classification'}
title_rows: list[dict[str,Any]] = [row for row in items if row['kind']=='title-ui-element']
assert {row['id'] for row in title_rows} == expected_title_ids
assert all(row['status']=='implemented-unverified' for row in title_rows)
assert manifest['statusCounts'] == {'not-ported':len(items)-len(title_rows),'implemented-unverified':len(title_rows)}
assert all(row['nativeRuntimeEvidence'] is None for row in items)
expected: dict[str, int] = {
  'live-string-entry':1970,
  'live-asset-path':1713,
  'download-pack':467,
  'live-dialogue-line':458,
  'live-card-definition':271,
  'live-dialogue-action-field':156,
  'live-crab-entity-record':118,
  'codex':114,
  'live-scene-record':102,
  'scene-pack-set':88,
  'achievement':61,
  'live-scene-cast-record':57,
  'title-ui-element':29,
  'live-flag-group':4,
  'live-bundle':4
}
achievement_items: list[dict[str,Any]] = [row for row in items if row['kind']=='achievement']
assert len(achievement_items) == 61
for row in achievement_items:
  source_entry: str = str(row.get('sourceEntryExpression',''))
  source_digest: str = str(row.get('sourceEntrySha256',''))
  assert source_entry
  assert len(source_entry.encode('utf-8')) == row['sourceByteLength']
  assert hashlib.sha256(source_entry.encode('utf-8')).hexdigest() == source_digest
for kind, amount in expected.items():
  assert sum(row['kind'] == kind for row in items) == amount, kind
print('live snapshot ledger: all 5,612 source rows are unique; 29 title UI rows are implemented-unverified, the other 5,583 remain not-ported, and the overall inventory is incomplete')

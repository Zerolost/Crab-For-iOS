from __future__ import annotations
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
parity=root/'Parity'
baseline=json.loads((parity/'live-2.6-baseline.json').read_text())
title=baseline['observedTitleScreen']
assert title['nativeParityStatus']=='in-progress-baseline-view'
assert len(title['elements'])==29
assert [x['id'] for x in title['elements'] if x['id'] in {'home.new-adventure','home.multiplayer','home.account','home.codex','home.preload','home.settings'}]==['home.new-adventure','home.multiplayer','home.account','home.codex','home.preload','home.settings']
assert baseline['observedLiveCounters']['codexTotal']==52
assert baseline['observedLiveCounters']['achievementsTotal']==61
assert len(baseline['bundleFiles'])==4
for bundle in baseline['bundleFiles']:
  assert bundle['sha256'] and bundle['bytes']>0
assert baseline['packIndex']['rows']==467
assert baseline['packIndex']['uniquePackNames']==466
assert baseline['assetPathCount']==1713
item_manifest=json.loads((parity/'live-2.6-item-manifest.json').read_text())
assert item_manifest['counts']['liveCodexRecords']==114
assert item_manifest['counts']['liveAchievementRecords']==61
assert item_manifest['counts']['livePackRows']==467
assert item_manifest['counts']['uniquePackIds']==466
assert item_manifest['counts']['uniqueAssetPaths']==1713
assert item_manifest['counts']['liveSceneRecords']==102
assert item_manifest['counts']['liveDialogueLines']==458
assert item_manifest['counts']['liveSceneCastRecords']==57
assert item_manifest['counts']['liveDialogueActionFields']==156
assert item_manifest['counts']['liveCardRecords']==271
assert item_manifest['counts']['liveCrabEntityRecords']==118
assert item_manifest['counts']['liveStringEntries']==1970
assert item_manifest['counts']['liveFlagGroups']==4
assert len(item_manifest['sourceBaseline']['catalogSha256'])==5
assert item_manifest['sourceBaseline']['sceneCatalogSha256']
assert item_manifest['counts']['uniqueNumericSceneIds']==33
assert item_manifest['counts']['titleUiElements']==29
assert item_manifest['counts']['items']==len(item_manifest['items'])
assert item_manifest['inventoryScope']['completeInventory'] is False
assert 'live internal control/state transitions and logic goldens for cards/scenes' in item_manifest['inventoryScope']['untrackedFamilies']
assert 'enemy/map/event/relic/state IDs' in item_manifest['inventoryScope']['untrackedFamilies']
assert len({item['key'] for item in item_manifest['items']})==len(item_manifest['items'])
assert item_manifest['statusCounts']=={'not-ported':len(item_manifest['items'])-29,'implemented-unverified':29}
assert len([item for item in item_manifest['items'] if item['kind']=='live-bundle'])==4
ui_rows=[item for item in item_manifest['items'] if item['kind']=='title-ui-element']
assert len(ui_rows)==29 and all(item['status']=='implemented-unverified' for item in ui_rows)
assert all(item['status']=='not-ported' for item in item_manifest['items'] if item['kind']!='title-ui-element')
print(f"live per-ID inventory: {item_manifest['counts']['items']} items; 29 title UI implemented-unverified, remaining {len(item_manifest['items'])-29} items not-ported")

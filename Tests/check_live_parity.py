from __future__ import annotations
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
parity=root/'Parity'
baseline=json.loads((parity/'live-2.6-baseline.json').read_text())
title=baseline['observedTitleScreen']
assert title['nativeParityStatus']=='not-ported'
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
print('live 2.6 native-parity baseline: 29 controls, 52 codex, 61 achievements, 467 pack rows, 1713 assets')

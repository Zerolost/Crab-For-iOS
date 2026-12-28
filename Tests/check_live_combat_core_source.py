from __future__ import annotations
import hashlib
import json
from pathlib import Path

root: Path = Path(__file__).resolve().parents[1]
contract_path: Path = root / 'Parity/live-combat-source-contract.json'
contract: dict[str,object] = json.loads(contract_path.read_text(encoding='utf-8'))
expected_bundle_hash: str = '2422eaf118ec439acdc531418da7818b08187fa9b0c2876fd47e68d7586b273b'
assert contract['kind']=='captured-live-combat-source-contract'
assert contract['sourceBundleSha256']==expected_bundle_hash
card: dict[str,object] = contract['card']
assert card['id']=='asm' and card['play']=='(e,t)=>e.hit(t.target,t.n.dmg)' and card['damage']==38
assert card['playSha256']=='15c9735fc796c1000b369911ff9a982bfa28ecdc2c5685b04ecb695adfe32a0d'
methods: dict[str,dict[str,object]] = contract['methods']
hit_method: dict[str,object] = methods['hit']
damage_method: dict[str,object] = methods['damage']
hit_source: str = str(hit_method['source'])
damage_source: str = str(damage_method['source'])
assert hit_method['sourceByteOffset']==1525454 and hit_method['sha256']=='018eadbd36171e76af58a0419009b7fa5202beb50f3aeb712f1c1882490f1ef8'
assert damage_method['sourceByteOffset']==1526059 and damage_method['sha256']=='30dd3595ed22f2c42d4bb15eb1558ebdd1c252181fd9d630e7a6d563ec09a83f'
assert hashlib.sha256(hit_source.encode('utf-8')).hexdigest()==hit_method['sha256']
assert hashlib.sha256(damage_source.encode('utf-8')).hexdigest()==damage_method['sha256']
assert all(token in hit_source for token in ['outgoing(t)','e.st.vuln','e.st.dodge','e.def.modify','this.damage(e,n,{kind:`hit`})'])
assert all(token in damage_source for token in ['Math.min(e.block,t)','e.st.shell','e.hp-=c','this.stats.dealt+=c','e.def.damaged?.'])
manifest: dict[str,object] = json.loads((root / 'Parity/live-2.6-item-manifest.json').read_text(encoding='utf-8'))
asm_row: dict[str,object] = next(row for row in manifest['items'] if row['kind']=='live-card-definition' and row['id']=='asm')
assert asm_row['record']['play']==card['play'] and asm_row['record']['numbers']['dmg']==card['damage']
header: str = (root / 'App/Sources/LiveCombatCore.h').read_text(encoding='utf-8')
implementation: str = (root / 'App/Sources/LiveCombatCore.c').read_text(encoding='utf-8')
tests: str = (root / 'Tests/LiveCombatCoreTests.c').read_text(encoding='utf-8')
project: str = (root / 'App/CrabNative.xcodeproj/project.pbxproj').read_text(encoding='utf-8')
workflow: str = (root / '.github/workflows/ios.yml').read_text(encoding='utf-8')
replay: str = (root / 'Tests/check_live_combat_replay.mjs').read_text(encoding='utf-8')
driver: str = (root / 'Tests/LiveCombatReplayDriver.c').read_text(encoding='utf-8')
assert 'live_combat_apply_nonlethal_damage' in header and 'live_combat_apply_nonlethal_damage' in implementation
assert 'LIVE_COMBAT_FEATURE_SHELL' in header and 'LIVE_COMBAT_FEATURE_DODGE' in header
assert 'state->unsupported_features!=0' in implementation.replace(' ','')
assert 'if (full >= state->hp)' in implementation
assert 'LIVE_COMBAT_FEATURE_SHELL' in tests and 'LIVE_COMBAT_FEATURE_DODGE' in tests
assert 'INT64_MAX' in tests and 'live_combat_apply_nonlethal_damage' in tests
assert 'LiveCombatCore.c' in project and 'LiveCombatCore.h' in project and 'LiveCombatReplayDriver.c' in project
assert 'live_combat_apply_nonlethal_damage' in replay and 'sourceNativeDifferential' in replay
assert 'live_combat_apply_nonlethal_damage' in driver
assert 'node Tests/check_live_combat_replay.mjs' in workflow
assert 'clang -std=c11 -Wall -Wextra -Werror -I App/Sources App/Sources/LiveCombatCore.c Tests/LiveCombatCoreTests.c' in workflow
assert '/tmp/live-combat-core-tests' in workflow
print('live combat source contract: pinned asm/hit/damage path, unsupported feature gates, Xcode membership and CI regression are linked')

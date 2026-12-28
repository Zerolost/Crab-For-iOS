from __future__ import annotations
import hashlib
import json
from pathlib import Path
from typing import Any

root: Path = Path('/var/minis/workspace/Native/repository')
live_root: Path = Path('/var/minis/workspace/Native/source/live-2.6')
reference_path: Path = live_root / 'reference/live-catalogs.json'
packs_path: Path = live_root / 'packs-index.json'
title_path: Path = root / 'Parity/live-2.6-title-elements.json'
output_path: Path = root / 'Parity/live-2.6-item-manifest.json'
reference: dict[str, Any] = json.loads(reference_path.read_text())
title: dict[str, Any] = json.loads(title_path.read_text())
bundle_path: Path = live_root / 'game.js'
bundle_bytes: bytes = bundle_path.read_bytes()
assert hashlib.sha256(bundle_bytes).hexdigest() == reference['source_sha256']
assert reference['codex_union_count'] == 114
assert reference['achievement_union_count'] == 61
assert reference['source_sha256'] == title['sourceBundleSha256']
items: list[dict[str, Any]] = []
for group_key, group_name in [('codex_tables', 'codex'), ('achievement_tables', 'achievement')]:
  seen: set[str] = set()
  for table in reference[group_key]:
    for item in table['items']:
      identifier: str = str(item['id'])
      key: str = f"{group_name}:{identifier}"
      assert key not in seen
      seen.add(key)
      source_fields: dict[str, Any] = {}
      if group_name == 'achievement':
        source_offset: int = int(item['source_byte_offset'])
        source_length: int = int(item['source_byte_length'])
        source_record_bytes: bytes = bundle_bytes[source_offset:source_offset + source_length]
        if len(source_record_bytes) != source_length or source_offset < 0 or source_offset + source_length > len(bundle_bytes):
          raise ValueError(f'Invalid achievement source span: {identifier}')
        source_fields = {
          'sourceEntryExpression': source_record_bytes.decode('utf-8'),
          'sourceEntrySha256': hashlib.sha256(source_record_bytes).hexdigest()
        }
      items.append({
        'key': key,
        'kind': group_name,
        'id': identifier,
        'liveTable': table['table'],
        'tableKind': table['kind'],
        'sourceByteOffset': item['source_byte_offset'],
        'sourceByteLength': item['source_byte_length'],
        'decodedStrings': item['decoded_strings'],
        **source_fields,
        'status': 'not-ported',
        'nativeRuntimeEvidence': None
      })
  expected: int = reference['codex_union_count'] if group_name == 'codex' else reference['achievement_union_count']
  assert len(seen) == expected
packs: dict[str, Any] = json.loads(packs_path.read_text())
pack_items: list[list[Any]] = packs['packs']
pack_names: set[str] = set()
asset_to_packs: dict[str, list[str]] = {}
for ordinal, row in enumerate(pack_items, 1):
  identifier: str = str(row[0])
  byte_count: int = int(row[1])
  members: list[str] = [str(value) for value in row[2]]
  pack_names.add(identifier)
  pack_key: str = f"pack:{ordinal}:{identifier}"
  items.append({'key':pack_key,'kind':'download-pack','ordinal':ordinal,'id':identifier,'bytes':byte_count,'members':members,'status':'not-ported','nativeRuntimeEvidence':None})
  for asset_path in members:
    asset_to_packs.setdefault(asset_path, []).append(pack_key)
for asset_path, pack_ids in sorted(asset_to_packs.items()):
  items.append({'key':f"live-asset:{asset_path}",'kind':'live-asset-path','path':asset_path,'packKeys':pack_ids,'status':'not-ported','nativeRuntimeEvidence':None})
scene_items: list[dict[str, Any]] = []
for scene_id, scene_pack_ids in sorted(packs.get('scenes', {}).items(), key=lambda pair: str(pair[0])):
  scene_key: str = f"live-scene-packs:{scene_id}"
  scene_items.append({'key':scene_key,'kind':'scene-pack-set','id':str(scene_id),'packIds':[str(value) for value in scene_pack_ids],'status':'not-ported','nativeRuntimeEvidence':None})
items.extend(scene_items)
scenes_path: Path = live_root / 'reference/scenes.json'
live_scenes: list[dict[str, Any]] = json.loads(scenes_path.read_text())
live_scene_items: list[dict[str, Any]] = []
live_dialogue_items: list[dict[str, Any]] = []
live_cast_items: list[dict[str, Any]] = []
live_action_items: list[dict[str, Any]] = []
numeric_scene_ids: set[int] = set()
for scene in live_scenes:
  scene_path: str = str(scene.get('path',scene.get('id','unknown')))
  lines: list[Any] = scene.get('lines',[])
  cast: list[Any] = scene.get('cast',[])
  numeric_scene: Any = scene.get('scene')
  if isinstance(numeric_scene,int):
    numeric_scene_ids.add(numeric_scene)
  live_scene_items.append({'key':f"live-scene:{scene_path}",'kind':'live-scene-record','id':str(scene.get('id','')),'path':scene_path,'play':scene.get('play'),'numericScene':numeric_scene,'lineCount':len(lines),'castCount':len(cast),'source':'captured-live-reference/scenes.json','status':'not-ported','nativeRuntimeEvidence':None})
  for line_index,line in enumerate(lines):
    if not isinstance(line,list):
      raise ValueError(f'Invalid live dialogue row: {scene_path}:{line_index}')
    speaker: str = str(line[0]) if len(line)>0 else ''
    text: str = str(line[1]) if len(line)>1 else ''
    options: dict[str,Any] = line[2] if len(line)>2 and isinstance(line[2],dict) else {}
    line_key: str = f"live-dialogue-line:{scene_path}:{line_index}"
    live_dialogue_items.append({'key':line_key,'kind':'live-dialogue-line','scenePath':scene_path,'lineIndex':line_index,'speaker':speaker,'text':text,'lineOptions':options,'source':'captured-live-reference/scenes.json','status':'not-ported','nativeRuntimeEvidence':None})
    for field,value in sorted(options.items()):
      live_action_items.append({'key':f"live-line-action:{scene_path}:{line_index}:{field}",'kind':'live-dialogue-action-field','scenePath':scene_path,'lineIndex':line_index,'field':str(field),'value':value,'source':'captured-live-reference/scenes.json','status':'not-ported','nativeRuntimeEvidence':None})
  for cast_index,actor in enumerate(cast):
    live_cast_items.append({'key':f"live-scene-cast:{scene_path}:{cast_index}",'kind':'live-scene-cast-record','scenePath':scene_path,'castIndex':cast_index,'record':actor,'source':'captured-live-reference/scenes.json','status':'not-ported','nativeRuntimeEvidence':None})
items.extend(live_scene_items)
items.extend(live_dialogue_items)
items.extend(live_cast_items)
items.extend(live_action_items)
scene_source_hash: str = hashlib.sha256(scenes_path.read_bytes()).hexdigest()
additional_data: list[dict[str, Any]] = []
for filename, kind in [('cards.json','live-card-definition'),('crabs.json','live-crab-entity-record')]:
  data_path: Path = live_root / 'reference' / filename
  data: dict[str, Any] = json.loads(data_path.read_text())
  for identifier, record in sorted(data.items()):
    if not isinstance(record,dict):
      raise ValueError(f'Invalid live record {filename}:{identifier}')
    encoded: bytes = json.dumps(record,ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()
    play_source: Any = record.get('play')
    additional_data.append({'key':f"{kind}:{identifier}",'kind':kind,'id':str(identifier),'sourceFile':f"reference/{filename}",'recordSha256':hashlib.sha256(encoded).hexdigest(),'record':record,'playSourceSha256':hashlib.sha256(str(play_source).encode()).hexdigest() if play_source is not None else None,'status':'not-ported','nativeRuntimeEvidence':None})
  expected_count: int = 271 if filename=='cards.json' else 118
  assert len(data)==expected_count
  assert hashlib.sha256(data_path.read_bytes()).hexdigest()
string_path: Path = live_root / 'reference/strings.json'
strings: dict[str,Any] = json.loads(string_path.read_text())
assert len(strings)==1970
for identifier, value in sorted(strings.items()):
  if not isinstance(value,str):
    raise ValueError(f'Invalid live string value: {identifier}')
  additional_data.append({'key':f"live-string:{identifier}",'kind':'live-string-entry','id':str(identifier),'value':value,'sourceFile':'reference/strings.json','status':'not-ported','nativeRuntimeEvidence':None})
flags_path: Path = live_root / 'reference/flags.json'
flags: dict[str,Any] = json.loads(flags_path.read_text())
for identifier, value in sorted(flags.items()):
  additional_data.append({'key':f"live-flag-group:{identifier}",'kind':'live-flag-group','id':str(identifier),'value':value,'sourceFile':'reference/flags.json','status':'not-ported','nativeRuntimeEvidence':None})
items.extend(additional_data)
ui_items: list[dict[str, Any]] = []
for element in title.get('elements', []):
  identifier=str(element['id'])
  ui_items.append({'key':f"live-ui:{identifier}",'kind':'title-ui-element','id':identifier,'baselineElement':element,'nativeImplementationFiles':['App/Sources/NativeTitleViewController.m','App/Sources/NativeHomeChrome.m','App/Sources/NativeCodexView.m'],'status':'implemented-unverified','nativeRuntimeEvidence':None})
items.extend(ui_items)
bundle_items: list[dict[str, Any]] = []
for name in ['game.js','phone.js','index.js','index.css']:
  bundle_path: Path = live_root / name
  bundle_items.append({'key':f"live-bundle:{name}",'kind':'live-bundle','path':name,'bytes':bundle_path.stat().st_size,'sha256':hashlib.sha256(bundle_path.read_bytes()).hexdigest(),'status':'not-ported','nativeRuntimeEvidence':None})
items.extend(bundle_items)
keys: list[str] = [str(item['key']) for item in items]
assert len(keys) == len(set(keys))
pack_hash: str = hashlib.sha256(packs_path.read_bytes()).hexdigest()
source_bundle_hash: str = str(reference['source_sha256'])
manifest: dict[str, Any] = {
  'schemaVersion': 1,
  'purpose': 'partial live snapshot per-ID inventory; does not claim exhaustive parity coverage or constitute a downloadable runtime package',
  'inventoryScope': {
    'coveredKinds':['title-ui-element','codex','achievement','download-pack','live-asset-path','scene-pack-set','live-bundle','live-scene-record','live-dialogue-line','live-scene-cast-record','live-dialogue-action-field','live-card-definition','live-crab-entity-record','live-string-entry','live-flag-group'],
    'untrackedFamilies':['live internal control/state transitions and logic goldens for cards/scenes','enemy/map/event/relic/state IDs','settings and account/network transitions','download/cache/rollback failure paths','remote audio/music rights and payload source','animations, renderer frames and media timings'],
    'completeInventory': False
  },
  'sourceBaseline': {
    'url': 'https://cubk.cn/rust-adventure/',
    'observedVersion': None,
    'bundleSha256': reference['source_sha256'],
    'packIndexSha256': pack_hash,
    'sceneCatalogSha256': scene_source_hash,
    'catalogSha256': {name:hashlib.sha256((live_root/'reference'/name).read_bytes()).hexdigest() for name in ['cards.json','crabs.json','strings.json','flags.json','achievements.json']},
    'capturedAt': title['capturedAt']
  },
  'deliveryArchitecture': {
    'appIsLauncher': True,
    'downloadCompleteGameContentFromGitHub': True,
    'nativeRuntimeOnly': True,
    'webKitAllowed': False,
    'githubCandidate': 'xiaohuangbo/Rattle-vs-Rust-adventure',
    'historicCommitCandidate': 'f0b230de1929520aff5f9ed4a2a231f0dcc32eea',
    'currentLiveEquivalentVerified': False,
    'contentManifestAndPublicationEndpoint': 'not-yet-verified'
  },
  'counts': {
    'titleUiElements': len(ui_items),
    'liveCodexRecords': reference['codex_union_count'],
    'liveAchievementRecords': reference['achievement_union_count'],
    'livePackRows': len(pack_items),
    'uniquePackIds': len(pack_names),
    'assetPathReferences': sum(len(row[2]) for row in pack_items),
    'uniqueAssetPaths': len(asset_to_packs),
    'scenePackSets': len(scene_items),
    'liveSceneRecords': len(live_scene_items),
    'liveDialogueLines': len(live_dialogue_items),
    'liveSceneCastRecords': len(live_cast_items),
    'liveDialogueActionFields': len(live_action_items),
    'liveCardRecords': 271,
    'liveCrabEntityRecords': 118,
    'liveStringEntries': len(strings),
    'liveFlagGroups': len(flags),
    'uniqueNumericSceneIds': len(numeric_scene_ids),
    'liveBundleFiles': len(bundle_items),
    'items': len(items)
  },
  'statusCounts': {status:sum(row['status']==status for row in items) for status in ['not-ported','implemented-unverified']},
  'items': items
}
output_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n')
print(json.dumps({'output': str(output_path), 'items': len(items), 'titleUi':len(ui_items), 'codex': reference['codex_union_count'], 'achievements': reference['achievement_union_count'], 'packRows':len(pack_items), 'uniquePacks':len(pack_names), 'assetReferences':sum(len(row[2]) for row in pack_items), 'uniqueAssetPaths':len(asset_to_packs), 'scenePackSets':len(scene_items), 'bundleFiles':len(bundle_items), 'bundleSha256': reference['source_sha256'], 'packIndexSha256': pack_hash}, ensure_ascii=False))

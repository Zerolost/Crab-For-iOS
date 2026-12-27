from __future__ import annotations
import hashlib
import json
from pathlib import Path
from typing import Any


def digest(path: Path) -> str:
  value: Any = hashlib.sha256()
  with path.open('rb') as source:
    while chunk := source.read(1024 * 1024):
      value.update(chunk)
  return value.hexdigest()


def main(source: Path, output: Path) -> None:
  pack_path: Path = source / 'packs-index.json'
  pack_index: dict[str, Any] = json.loads(pack_path.read_text())
  rows: list[list[Any]] = pack_index['packs']
  pack_names: set[str] = set()
  asset_to_packs: dict[str, list[str]] = {}
  packs: list[dict[str, Any]] = []
  for ordinal, row in enumerate(rows, 1):
    name: str = str(row[0])
    size: int = int(row[1])
    members: list[str] = [str(item) for item in row[2]]
    pack_names.add(name)
    for member in members:
      asset_to_packs.setdefault(member, []).append(name)
    packs.append({'ordinal': ordinal, 'id': name, 'bytes': size, 'members': members, 'status': 'not-native-parity-verified'})
  bundles: list[dict[str, Any]] = []
  for path in sorted(source.iterdir()):
    if path.is_file() and path.name in {'game.js', 'phone.js', 'index.js', 'index.css'}:
      bundles.append({'path': path.name, 'bytes': path.stat().st_size, 'sha256': digest(path), 'status': 'baseline-only'})
  scenes: list[dict[str, Any]] = []
  for scene_id, scene_packs in sorted(pack_index.get('scenes', {}).items(), key=lambda item: str(item[0])):
    scenes.append({'id': str(scene_id), 'packs': [str(name) for name in scene_packs], 'status': 'not-native-parity-verified'})
  duplicate_assets: dict[str, list[str]] = {name: pack_list for name, pack_list in asset_to_packs.items() if len(pack_list) > 1}
  duplicate_packs: list[str] = sorted(name for name in pack_names if sum(1 for row in rows if str(row[0]) == name) > 1)
  codex_path: Path = output / 'live-2.6-codex.json'
  codex_manifest: dict[str, Any] | None = json.loads(codex_path.read_text()) if codex_path.is_file() else None
  title_elements: dict[str, Any] = json.loads((output / 'live-2.6-title-elements.json').read_text()) if (output / 'live-2.6-title-elements.json').is_file() else {}
  result: dict[str, Any] = {
    'baseline': {'url': 'https://cubk.cn/rust-adventure/', 'observedVersion': '2.6', 'observedDate': '2026-12-27', 'nativeParityStatus': 'not-complete'},
    'observedLiveCounters': {'online': 47, 'achievementsTotal': 61, 'codexTotal': 52, 'downloadRoute': '海外', 'displayedDownloadSize': '227.8 MB'},
    'observedTitleScreen': {
      **title_elements,
      'title': '钓蟹大冒险',
      'windowTitle': 'crab-adventure',
      'primaryMenu': [
        {'id': 'new-adventure', 'label': '新的冒险'},
        {'id': 'multiplayer', 'label': '多人游戏'},
        {'id': 'account', 'label': '账号'},
        {'id': 'codex', 'label': '螃蟹图鉴', 'progress': '1/52'},
        {'id': 'preload', 'label': '预载游戏', 'version': '2.6', 'size': '227.8 MB'},
        {'id': 'settings', 'label': '设置'}
      ],
      'windowControls': ['menu', 'play', 'search', 'settings', 'minimize', 'close'],
      'sideRail': ['folder', 'notifications', 'list'],
      'downloadRouteToast': {'label': '下载线路：海外', 'action': '更改'},
      'footer': {'publisher': '由沈阳铜硼钾科技有限公司出品', 'links': ['隐私政策', '服务条款'], 'community': 'QQ群交流：858714745', 'online': 47, 'achievementProgress': '0/61', 'classification': '非商业用途'},
      'screenshot': 'live-2.6-home-screenshot.jpg',
      'screenshotSamples': ['live-2.6-home-screenshot.jpg', 'live-2.6-home-animated-crabs.jpg'],
      'elementManifest': 'live-2.6-title-elements.json',
      'status': 'baseline-only'
    },
    'codexManifest': codex_manifest,
    'bundleFiles': bundles,
    'packIndex': {'sha256': digest(pack_path), 'bytes': pack_path.stat().st_size, 'rows': len(rows), 'uniquePackNames': len(pack_names), 'declaredPackBytes': sum(int(row[1]) for row in rows), 'sceneEntries': scenes, 'packs': packs},
    'assetPathCount': len(asset_to_packs),
    'assetPaths': [{'path': name, 'packIds': asset_to_packs[name], 'status': 'not-native-parity-verified'} for name in sorted(asset_to_packs)],
    'duplicatePackIds': duplicate_packs,
    'duplicateAssetPaths': duplicate_assets,
    'historicalUploadSnapshot': {'commit': 'f0b230de1929520aff5f9ed4a2a231f0dcc32eea', 'extractedCards': 335, 'extractedCrabs': 140, 'extractedScenes': 129, 'extractedAchievements': 17, 'isCurrentLiveBaseline': False}
  }
  output.mkdir(parents=True, exist_ok=True)
  (output / 'live-2.6-baseline.json').write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
  summary: list[str] = [
    '# Current live 2.6 parity inventory',
    '',
    'Source: actual page observation and its loaded bundle/pack manifest, not the historical ZIP extraction.',
    '',
    '## Observed UI baseline',
    '',
    '- Page title: 钓蟹大冒险',
    '- Live version: 2.6',
    '- Displayed download size: 227.8 MB',
    '- Codex: 1/52',
    '- Achievements: 0/61',
    '- Online count at capture: 47',
    '- Download route: 海外',
    '',
    '### Per-control rectangles and states',
    '',
    *[f"- `{element['id']}` · {element.get('label', element.get('text', element.get('alt', '')))} · box `{element.get('box', element.get('region', 'unspecified'))}` · status `{element.get('nativeParityStatus', 'not-ported')}`" for element in title_elements.get('elements', [])],
    '',
    '### Captured modal and source',
    '',
    f"- Codex modal: `{title_elements.get('codexModal', {})}`",
    '- Exact title screenshot and modal reference: `live-2.6-title-elements.json` and its referenced images.',
    '- Current 52 codex IDs and decoded quotes: `live-2.6-codex.json`.',
    '- Animated crab floor samples: `live-2.6-home-screenshot.jpg` and `live-2.6-home-animated-crabs.jpg`.',
    '',
    '## Exact loaded bundle files',
    '',
    '| File | Bytes | SHA-256 | Port status |',
    '|---|---:|---|---|'
  ]
  for bundle in bundles:
    summary.append(f"| `{bundle['path']}` | {bundle['bytes']} | `{bundle['sha256']}` | baseline only |")
  summary.extend(['', '## Resource packs and scene references', '', f'- Pack index SHA-256: `{digest(pack_path)}`', f'- Pack rows: {len(rows)}; unique pack names: {len(pack_names)}; declared bytes: {sum(int(row[1]) for row in rows)}', f'- Scene entries: {len(scenes)}', f'- Unique packed asset paths: {len(asset_to_packs)}', f'- Duplicate pack IDs: {len(duplicate_packs)}', f'- Asset paths referenced from multiple packs: {len(duplicate_assets)}', '', 'The exact per-pack membership, byte count and per-scene pack list are in `live-2.6-baseline.json`. All entries are baseline-only/not yet native-parity-verified.', '', '## Source freshness warning', '', 'The current user-provided title screenshot shows 52 codex entries and 61 achievements (progress 1/52 and 0/61), not 152 entries. Online count was 47 at screenshot time and is dynamic. The historical GitHub snapshot extracted 335 cards, 140 crab-like records, 129 scenes and 17 achievements; these are not equivalent to the live UI counter categories.', ''])
  (output / 'live-2.6-checklist.md').write_text('\n'.join(summary))
  print(json.dumps({'bundles': len(bundles), 'packRows': len(rows), 'uniquePacks': len(pack_names), 'sceneEntries': len(scenes), 'assetPaths': len(asset_to_packs), 'duplicates': len(duplicate_assets)}, ensure_ascii=False))


if __name__ == '__main__':
  root: Path = Path(__file__).resolve().parents[1]
  main(root.parent / 'source' / 'live-2.6', root / 'Parity')

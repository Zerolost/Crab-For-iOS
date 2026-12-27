import argparse
import hashlib
import json
import subprocess
from pathlib import Path
from typing import Any


def digest(path: Path) -> str:
  value: Any = hashlib.sha256()
  with path.open('rb') as stream:
    for block in iter(lambda: stream.read(1024 * 1024), b''):
      value.update(block)
  return value.hexdigest()


def files_under(path: Path) -> list[Path]:
  result = subprocess.run(['rg', '--files', str(path)], check=True, capture_output=True, text=True)
  return sorted((Path(line) for line in result.stdout.splitlines()), key=lambda item: item.relative_to(path).as_posix())


def source_record(value: Any) -> Any:
  if isinstance(value, dict):
    return {key: source_record(item) for key, item in sorted(value.items())}
  if isinstance(value, list):
    return [source_record(item) for item in value]
  return value


def main() -> None:
  parser = argparse.ArgumentParser()
  parser.add_argument('upstream', type=Path)
  parser.add_argument('output', type=Path)
  args = parser.parse_args()
  root: Path = args.upstream.resolve()
  output: Path = args.output.resolve()
  reference: Path = root / 'reference'
  data: dict[str, Any] = {name: json.loads((reference / f'{name}.json').read_text()) for name in ['cards', 'crabs', 'scenes', 'achievements', 'strings', 'flags']}
  bundle_names: list[str] = ['original/index.html', 'original/js/index-B1GK2sDd.js', 'original/js/game-BGYJVL81.js', 'original/js/game-BGYJVL81.orig.js', 'original/js/game-BGYJVL81.patched.js', 'original/js/phone-aikSLcP9.js', 'original/js/game-TIk6BN37.css', 'original/js/index-Hk7aTmZn.css', 'original/js/i18n-map.js']
  bundles: list[dict[str, Any]] = []
  for name in bundle_names:
    path: Path = root / name
    if path.is_file():
      bundles.append({'path': name, 'bytes': path.stat().st_size, 'sha256': digest(path)})
  asset_root: Path = root / 'original/assets'
  asset_files: list[dict[str, Any]] = []
  for path in files_under(asset_root):
    asset_files.append({'path': path.relative_to(root).as_posix(), 'bytes': path.stat().st_size, 'sha256': digest(path)})
  pack_root: Path = root / 'original/packs'
  pack_files: list[dict[str, Any]] = []
  for path in files_under(pack_root):
    pack_files.append({'path': path.relative_to(root).as_posix(), 'bytes': path.stat().st_size, 'sha256': digest(path)})
  cards: list[dict[str, Any]] = []
  for identifier, card in sorted(data['cards'].items()):
    play: Any = card.get('play')
    play_bytes: bytes = play.encode() if isinstance(play, str) else b''
    cards.append({'id': identifier, 'name': card.get('name'), 'cost': card.get('cost'), 'rarity': card.get('rarity'), 'school': card.get('school'), 'has_play': isinstance(play, str), 'play_sha256': hashlib.sha256(play_bytes).hexdigest() if play_bytes else None, 'number_keys': sorted(card.get('numbers', {}).keys()) if isinstance(card.get('numbers'), dict) else [], 'record_sha256': hashlib.sha256(json.dumps(source_record(card), ensure_ascii=False, sort_keys=True, separators=(',', ':')).encode()).hexdigest(), 'port_status': 'not parity-verified'})
  scenes: list[dict[str, Any]] = []
  lines: list[dict[str, Any]] = []
  for ordinal, scene in enumerate(data['scenes']):
    scene_id: str = str(scene.get('id', ''))
    scene_lines: list[Any] = scene.get('lines', []) if isinstance(scene.get('lines'), list) else []
    scenes.append({'ordinal': ordinal, 'id': scene_id, 'scene_number': scene.get('scene'), 'path': scene.get('path'), 'play': scene.get('play'), 'cast': [item.get('id') for item in scene.get('cast', []) if isinstance(item, dict)], 'line_count': len(scene_lines), 'record_sha256': hashlib.sha256(json.dumps(source_record(scene), ensure_ascii=False, sort_keys=True, separators=(',', ':')).encode()).hexdigest(), 'port_status': 'not parity-verified'})
    for line_index, line in enumerate(scene_lines):
      lines.append({'scene_ordinal': ordinal, 'scene_id': scene_id, 'line_index': line_index, 'speaker': line.get('who') if isinstance(line, dict) else None, 'line_sha256': hashlib.sha256(json.dumps(source_record(line), ensure_ascii=False, sort_keys=True, separators=(',', ':')).encode()).hexdigest(), 'port_status': 'not parity-verified'})
  crabs: list[dict[str, Any]] = []
  for identifier, crab in sorted(data['crabs'].items()):
    crabs.append({'id': identifier, 'name': crab.get('name'), 'record_sha256': hashlib.sha256(json.dumps(source_record(crab), ensure_ascii=False, sort_keys=True, separators=(',', ':')).encode()).hexdigest(), 'port_status': 'not parity-verified'})
  achievements: list[dict[str, Any]] = []
  for identifier, achievement in sorted(data['achievements'].items()):
    achievements.append({'id': identifier, 'record_sha256': hashlib.sha256(json.dumps(source_record(achievement), ensure_ascii=False, sort_keys=True, separators=(',', ':')).encode()).hexdigest(), 'port_status': 'not parity-verified'})
  strings: list[dict[str, Any]] = []
  for key, value in sorted(data['strings'].items()):
    payload: bytes = json.dumps(source_record(value), ensure_ascii=False, sort_keys=True, separators=(',', ':')).encode()
    strings.append({'key': key, 'value_sha256': hashlib.sha256(payload).hexdigest(), 'port_status': 'not parity-verified'})
  manifest: dict[str, Any] = {'schema_version': 1, 'upstream_commit': 'f0b230de1929520aff5f9ed4a2a231f0dcc32eea', 'original_entry': 'original/index.html', 'counts': {'cards': len(cards), 'cards_with_play': sum(1 for item in cards if item['has_play']), 'crabs': len(crabs), 'scenes': len(scenes), 'dialogue_lines': len(lines), 'achievements': len(achievements), 'strings': len(strings), 'flags': len(data['flags'].get('brushes', {})), 'direct_assets': len(asset_files), 'encrypted_packs_and_indexes': len(pack_files)}, 'bundles': bundles, 'cards': cards, 'crabs': crabs, 'scenes': scenes, 'dialogue_lines': lines, 'achievements': achievements, 'strings': strings, 'flags': source_record(data['flags']), 'direct_assets': asset_files, 'packs': pack_files}
  output.mkdir(parents=True, exist_ok=True)
  target: Path = output / 'original-parity-manifest.json'
  target.write_text(json.dumps(manifest, ensure_ascii=False, sort_keys=True, separators=(',', ':')) + '\n')
  print(json.dumps({'counts': manifest['counts'], 'manifest_bytes': target.stat().st_size, 'sha256': digest(target)}, ensure_ascii=False, sort_keys=True))


if __name__ == '__main__':
  main()

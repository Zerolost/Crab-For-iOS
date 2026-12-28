from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
from typing import Any

ROOT: Path = Path('/var/minis/workspace/Native/repository')
SOURCE: Path = Path('/var/minis/workspace/Native/source/Rattle-vs-Rust-adventure-main')
OUTPUT: Path = ROOT / 'Parity/legacy-nonmedia-content-audit.json'
COMMIT: str = 'f0b230de1929520aff5f9ed4a2a231f0dcc32eea'
ALLOWED_DATA: tuple[str, ...] = ('reference/cards.json', 'reference/crabs.json', 'reference/scenes.json', 'reference/achievements.json', 'reference/strings.json', 'reference/flags.json')
AUDIO_EXTENSIONS: frozenset[str] = frozenset({'.mp3', '.m4a', '.wav', '.aac', '.ogg', '.flac', '.opus', '.mp4', '.mov', '.m4v'})
ALLOWED_ASSET_EXTENSIONS: frozenset[str] = frozenset({'.webp', '.glb', '.gltf', '.bin', '.hdr', '.png', '.svg', '.jpg', '.jpeg', '.ttf', '.woff', '.woff2', '.json'})

def digest(path: Path) -> str:
  value: Any = hashlib.sha256()
  with path.open('rb') as handle:
    while chunk := handle.read(1024 * 1024):
      value.update(chunk)
  return value.hexdigest()

def entry(path: Path, role: str, source_root: Path) -> dict[str, Any]:
  if path.is_symlink() or not path.is_file():
    raise ValueError(f'Content file is not a regular file: {path}')
  relative: str = path.relative_to(source_root).as_posix()
  if relative.startswith('/') or '..' in Path(relative).parts:
    raise ValueError(f'Unsafe source path: {relative}')
  return {'path':relative,'role':role,'bytes':path.stat().st_size,'sha256':digest(path)}


def file_set_sha256(files: list[dict[str, Any]]) -> str:
  canonical: list[dict[str, Any]] = sorted(
    [{'path':str(item['path']),'bytes':int(item['bytes']),'sha256':str(item['sha256'])} for item in files],
    key=lambda item:item['path']
  )
  encoded: bytes = json.dumps(canonical,sort_keys=True,separators=(',',':')).encode('utf-8')
  return hashlib.sha256(encoded).hexdigest()


def main() -> None:
  parser: argparse.ArgumentParser = argparse.ArgumentParser()
  parser.add_argument('--source-root', type=Path, default=SOURCE)
  parser.add_argument('--output', type=Path, default=OUTPUT)
  args: argparse.Namespace = parser.parse_args()
  source_root: Path = args.source_root.resolve(strict=True)
  files: list[dict[str, Any]] = []
  for name in ALLOWED_DATA:
    path: Path = source_root / name
    files.append(entry(path, 'catalog-data', source_root))
  asset_root: Path = source_root / 'original/assets'
  media_root: Path = source_root / 'original'
  blocked_media: list[dict[str, Any]] = []
  for path in sorted(media_root.rglob('*')):
    if path.is_symlink() or not path.is_file() or path.suffix.lower() not in AUDIO_EXTENSIONS:
      continue
    blocked_media.append({'path':path.relative_to(source_root).as_posix(),'format':path.suffix.lower(),'localProvided':True,'localBytes':path.stat().st_size,'remoteEligible':False,'rightsStatus':'not-verified'})
  for path in sorted(asset_root.rglob('*')):
    if path.is_symlink():
      raise ValueError(f'Symlink in content tree: {path}')
    if not path.is_file():
      continue
    suffix: str = path.suffix.lower()
    if suffix in AUDIO_EXTENSIONS:
      continue
    if suffix not in ALLOWED_ASSET_EXTENSIONS:
      raise ValueError(f'Unclassified original asset: {path}')
    role: str = 'model-data' if suffix in {'.glb','.gltf','.bin'} else 'image-environment' if suffix == '.hdr' else 'font' if suffix in {'.ttf','.woff','.woff2'} else 'scene-asset'
    files.append(entry(path, role, source_root))
  keys: list[str] = [str(item['path']) for item in files]
  if len(keys) != len(set(keys)):
    raise ValueError('Duplicate paths in content manifest')
  file_set_hash: str = file_set_sha256(files)
  identity_path: Path = ROOT / 'Parity/native-content-remote-identity.json'
  identity: dict[str, Any] = json.loads(identity_path.read_text()) if identity_path.is_file() else {}
  identity_verified: bool = (
    identity.get('repository') == 'xiaohuangbo/Rattle-vs-Rust-adventure'
    and identity.get('commit') == COMMIT
    and identity.get('commitTreeSha') == identity.get('remoteTreeSha')
    and identity.get('manifestFiles') == len(files)
    and identity.get('verifiedFiles') == len(files)
    and identity.get('mismatches') == []
    and identity.get('treeTruncated') is False
    and identity.get('metadataOnlyRequest') is True
    and identity.get('mediaContentFetched') is False
    and identity.get('encryptedPakContentFetched') is False
    and identity.get('identityVerified') is True
    and identity.get('fileSetSha256') == file_set_hash
  )
  manifest: dict[str, Any] = {
    'schemaVersion':1,
    'kind':'legacy-nonmedia-content-audit',
    'completeContent':False,
    'completionBlockers':['local audio/video copies exist but remote GitHub redistribution rights are not verified','the verified historic GitHub snapshot is not reconciled item-by-item against the captured live baseline','440 encrypted .pak files are excluded and not inspected or decrypted'],
    'source':{'repository':'xiaohuangbo/Rattle-vs-Rust-adventure','commitCandidate':COMMIT,'localGitMetadataPresent':(source_root / '.git').exists(),'perFileRemoteIdentityVerified':identity_verified,'remoteTreeSha':identity.get('remoteTreeSha'),'fileSetSha256':file_set_hash,'downloadAllowed':False,'provenance':'GitHub commit/tree metadata and immutable blob IDs were compared with all allowlisted local files; download remains disabled because the content payload is incomplete and rights blockers remain','liveBundleSha256':'2422eaf118ec439acdc531418da7818b08187fa9b0c2876fd47e68d7586b273b'},
    'transport':{'urlPrefix':f'https://raw.githubusercontent.com/xiaohuangbo/Rattle-vs-Rust-adventure/{COMMIT}/','httpsOnly':True,'allowedRoots':['reference/','original/assets/'],'maxConcurrentRequests':4,'enabled':False},
    'counts':{'files':len(files),'catalogDataFiles':len(ALLOWED_DATA),'remoteAudioVideoFilesExcluded':len(blocked_media),'encryptedPaksExcluded':len(list((source_root/'original/packs').glob('*.pak'))) if (source_root/'original/packs').is_dir() else 0,'bytes':sum(int(item['bytes']) for item in files)},
    'blockedMedia':blocked_media,
    'files':files
  }
  args.output.parent.mkdir(parents=True,exist_ok=True)
  args.output.write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
  blocked_media: list[dict[str, Any]] = manifest['blockedMedia']
  assert len(blocked_media) == manifest['counts']['remoteAudioVideoFilesExcluded']
  assert all((source_root / item['path']).is_file() for item in blocked_media)
  assert manifest['counts']['encryptedPaksExcluded'] == 440
  assert not any(item['path'].endswith('.pak') for item in manifest['files'])
  assert not any(Path(item['path']).suffix.lower() in AUDIO_EXTENSIONS for item in manifest['files'])
  print(json.dumps({'output':str(args.output),'files':len(files),'bytes':manifest['counts']['bytes'],'audioVideoExcluded':len(blocked_media),'encryptedPaksExcluded':manifest['counts']['encryptedPaksExcluded'],'sourceCommitCandidate':COMMIT,'localGitMetadataPresent':manifest['source']['localGitMetadataPresent']},ensure_ascii=False))

if __name__ == '__main__':
  main()

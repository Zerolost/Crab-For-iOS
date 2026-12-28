from __future__ import annotations
import hashlib
import json
import re
from pathlib import Path
from typing import Any

root: Path = Path(__file__).resolve().parents[1]
manifest_path: Path = root / 'App/Resources/native-content-manifest.json'
manifest: dict[str, Any] = json.loads(manifest_path.read_text())
assert manifest['schemaVersion'] == 2
assert manifest['kind'] == 'native-content-closure'
assert manifest['payloadComplete'] is True
assert manifest['runtimeParityVerified'] is False
assert manifest['source']['commit'] == 'f0b230de1929520aff5f9ed4a2a231f0dcc32eea'
assert manifest['source']['remoteTreeSha'] == '5b8bc0ab022cb68e9450a8bbdc01d9c5926ca8a4'
assert manifest['source']['perFileRemoteIdentityVerified'] is True
assert manifest['source']['remoteDeliveryAuthorized'] is False
assert manifest['source']['remoteMediaRightsVerified'] is False
assert manifest['transport']['enabled'] is False
assert manifest['contentPolicy']['mediaLocalCopiesPresent'] is True
assert manifest['contentPolicy']['mediaRemoteRightsVerified'] is False
assert manifest['contentPolicy']['encryptedPackCount'] == 440
assert manifest['contentPolicy']['encryptedPacksRequiredForNativeRuntime'] is False
files: list[dict[str, Any]] = manifest['files']
assert len(files) == 1464
assert manifest['counts']['files'] == 1464
assert manifest['counts']['bytes'] == 231806186
assert manifest['counts']['catalogDataFiles'] == 6
assert manifest['counts']['packIndexFiles'] == 1
assert manifest['counts']['mediaFiles'] == 287
assert manifest['counts']['modelFiles'] == 199
assert manifest['counts']['sceneAssetFiles'] == 957
assert manifest['counts']['fontFiles'] == 8
assert manifest['counts']['environmentFiles'] == 6
assert manifest['counts']['encryptedPacksExcluded'] == 440
identity: dict[str, Any] = json.loads((root / 'Parity/native-content-full-remote-identity.json').read_text())
assert identity['repository'] == manifest['source']['repository']
assert identity['commit'] == manifest['source']['commit']
assert identity['identityVerified'] is True
assert identity['downloadAllowed'] is False
assert identity['verifiedFiles'] == len(files)
assert identity['mismatches'] == []
assert identity['fileSetSha256'] == manifest['source']['fileSetSha256']
canonical = sorted(({'path':item['path'],'bytes':int(item['bytes']),'sha256':item['sha256']} for item in files),key=lambda item:item['path'])
computed_file_set: str = hashlib.sha256(json.dumps(canonical,sort_keys=True,separators=(',',':')).encode('utf-8')).hexdigest()
assert computed_file_set == manifest['source']['fileSetSha256']
assert identity['remoteTreeSha'] == manifest['source']['remoteTreeSha']
assert len({item['path'] for item in files}) == len(files)
for item in files:
  relative: str = item['path']
  assert not relative.startswith('/')
  assert '..' not in Path(relative).parts
  assert relative.startswith(('reference/','original/assets/')) or relative == 'original/packs/index-ffb0a4d1a1.json'
  assert re.fullmatch(r'[0-9a-f]{64}',item['sha256'])
  assert item['remoteURL'] == manifest['transport']['urlPrefix'] + relative
assert any(item['path'] == 'reference/cards.json' for item in files)
assert any(item['path'] == 'original/packs/index-ffb0a4d1a1.json' for item in files)
assert any(item['path'] == 'original/assets/music/battle/v.mp3' and item['role'] == 'audio-video' for item in files)
store_source: str = (root / 'App/Sources/NativeContentStore.m').read_text()
start_position: int = store_source.index('- (BOOL)startDownloadWithProgress:')
gate_position: int = store_source.index('!self.sourceProvenanceVerified || !self.downloadEnabled || !self.completeContent || !self.runtimeParityVerified || self.blockerCount!=0',start_position)
session_position: int = store_source.index('NSURLSessionConfiguration *configuration=',start_position)
assert gate_position < session_position
assert 'NativeContentStoreFileSetDigest(files,nil)' in store_source
assert '!self.runtimeParityVerified || self.blockerCount!=0' in store_source
assert '_sourceProvenanceVerified=perFile && [source[@"remoteTreeSha"] isEqual:NativeContentStoreRemoteTree] && [source[@"fileSetSha256"] isEqual:NativeContentStoreFileSetSHA256];' in store_source
assert '_downloadEnabled=remoteAuthorized && transportEnabled && mediaRights;' in store_source
assert 'sourceMediaRights!=mediaRights' in store_source
assert 'remoteMediaRightsVerified' in store_source
assert 'original/packs/index-ffb0a4d1a1.json' in store_source
assert 'O_NOFOLLOW' in store_source
assert 'lstat(' in store_source
assert 'struct stat activeStatus' in store_source
assert 'self.downloadInProgress=YES;' in store_source
assert '|| !payloadComplete) return NativeContentStoreInvalidManifest(error);' in store_source
assert '|| !payloadComplete || runtimeParity)' not in store_source
assert 'downloadInProgress=YES;' in store_source
space_guard_position: int = store_source.index('Not enough free space for the verified content plus a 32 MiB safety margin.')
download_lock_position: int = store_source.index('self.downloadInProgress=YES;',start_position)
assert space_guard_position < download_lock_position
main_source: str = (root / 'App/Sources/main.m').read_text()
title_source: str = (root / 'App/Sources/NativeTitleViewController.m').read_text()
assert 'NativeTitleViewController' in main_source
assert 'NativeLauncherViewController' in title_source and '[strongSelf openContentLauncher]' in title_source
assert 'NativeGame' not in main_source
print('native closure: 1,464 hash-pinned GitHub files including local media; 440 encrypted packs excluded; remote delivery and activation locked')

from __future__ import annotations
import hashlib
import json
from pathlib import Path
from typing import Any

root: Path = Path(__file__).resolve().parents[1]
report_path: Path = root / 'Parity/native-content-full-remote-identity.json'
manifest_path: Path = root / 'App/Resources/native-content-manifest.json'
report: dict[str, Any] = json.loads(report_path.read_text(encoding='utf-8'))
manifest: dict[str, Any] = json.loads(manifest_path.read_text(encoding='utf-8'))
assert report['repository'] == 'xiaohuangbo/Rattle-vs-Rust-adventure'
assert report['commit'] == 'f0b230de1929520aff5f9ed4a2a231f0dcc32eea'
assert report['commitTreeSha'] == report['remoteTreeSha'] == manifest['source']['remoteTreeSha']
assert report['treeTruncated'] is False
assert report['manifestFiles'] == report['verifiedFiles'] == 1464
assert report['mismatches'] == []
assert report['identityVerified'] is True
assert report['metadataOnlyRequest'] is True
assert report['mediaContentFetched'] is False
assert report['encryptedPakContentFetched'] is False
assert report['downloadAllowed'] is False
assert report['manifestSha256'] == hashlib.sha256(manifest_path.read_bytes()).hexdigest()
assert manifest['source']['perFileRemoteIdentityVerified'] is True
assert manifest['source']['remoteDeliveryAuthorized'] is False
assert manifest['transport']['enabled'] is False
assert manifest['payloadComplete'] is True
assert manifest['runtimeParityVerified'] is False
print('GitHub fixed commit verified 1,464 file blobs by metadata only; media bodies were not fetched and delivery remains locked')

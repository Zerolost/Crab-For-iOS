import hashlib
import json
import re
from pathlib import Path
from typing import Any

root: Path = Path(__file__).resolve().parents[1]
diff: dict[str, Any] = json.loads((root / 'Parity/live-2.6-github-content-diff.json').read_text(encoding='utf-8'))
ledger: dict[str, Any] = json.loads((root / 'Parity/live-local-candidate-map.json').read_text(encoding='utf-8'))
rows: list[dict[str, Any]] = ledger['rows']
assert ledger['schemaVersion'] == 1
assert ledger['kind'] == 'live-only-local-source-candidate-map'
assert ledger['liveBundleSha256'] == diff['liveBaseline']['capturedBundleSha256']
assert ledger['diffSha256'] == hashlib.sha256(json.dumps(diff, sort_keys=True, ensure_ascii=False, separators=(',', ':')).encode('utf-8')).hexdigest()
assert ledger['fixedSourceCommit'] == diff['fixedGitHubCandidate']['commit']
assert len(rows) == diff['coverage']['liveOnlyPaths'] == 267
assert [row['livePath'] for row in rows] == diff['coverage']['liveOnly']
assert len({row['livePath'] for row in rows}) == len(rows)
assert ledger['counts'] == {
  'liveOnlyPaths': 267,
  'withCandidates': 51,
  'unmatchedPaths': 216,
  'exactLiveIdentityVerified': 0,
  'candidateFiles': 40,
  'ignoredZeroByteReferences': 13,
  'ignoredZeroByteFiles': 3
}
assert ledger['authorization']['musicUse'] == 'user-reports-direct-rightsholder-permission'
assert ledger['authorization']['remoteMusicFetched'] is False
candidate_files: set[str] = set()
for row in rows:
  assert row['livePathSha256Available'] is False
  assert row['verifiedLiveIdentity'] is False
  assert isinstance(row['ignoredZeroByteCandidates'], list)
  for candidate in row['localCandidates']:
    assert candidate['candidateKind'] in {
      'same-relative-path',
      'same-basename-or-unsegmented-source',
      'same-basename-different-directory',
      'same-basename-different-container-and-directory'
    }
    assert isinstance(candidate['bytes'], int) and candidate['bytes'] > 0
    assert re.fullmatch(r'[0-9a-f]{64}', candidate['sha256'])
    candidate_files.add(candidate['path'])
assert len(candidate_files) == ledger['counts']['candidateFiles']
print('local candidate map: 267 live-only paths tracked, 51 paths with hash-pinned local candidates across 40 files, 0 live-byte identities verified; closure remains incomplete')

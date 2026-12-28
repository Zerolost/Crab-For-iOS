from __future__ import annotations
import json
from pathlib import Path
from typing import Any

root: Path = Path(__file__).resolve().parents[1]
report: dict[str, Any] = json.loads((root / 'Parity/live-2.6-github-content-diff.json').read_text(encoding='utf-8'))
coverage: dict[str, Any] = report['coverage']
assert report['liveBaseline']['uniqueAssetPaths'] == 1713
assert report['liveBaseline']['packRows'] == 467
assert report['fixedGitHubCandidate']['nativeLooseAssetPaths'] == 1457
assert report['tableCounts']['fixedGitHubCandidate'] == {'cards':335,'crabs':140,'scenes':129,'achievements':17,'strings':7877,'flags':4}
assert report['tableCounts']['capturedLiveBaseline'] == {'cards':271,'crabs':118,'scenes':102,'achievements':61,'strings':1970,'flags':4}
assert report['tableCounts']['equal'] is False
assert coverage['matchedPaths'] == 1446
assert len(coverage['liveOnly']) == coverage['liveOnlyPaths'] == 267
assert len(coverage['githubOnly']) == coverage['githubOnlyPaths'] == 11
assert coverage['liveOnlyMediaPaths'] == 194
assert coverage['liveOnlyNonmediaPaths'] == 73
assert coverage['complete'] is False
assert report['decision'].startswith('blocked:')
assert not any('/' not in item for item in coverage['liveOnly'])
print('live/GitHub content closure diff: 1,446 matched, 267 current live paths absent, 11 pinned snapshot paths stale; delivery remains blocked')

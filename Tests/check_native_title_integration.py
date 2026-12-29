from __future__ import annotations
import hashlib
import json
import plistlib
from pathlib import Path
import re

root: Path = Path(__file__).resolve().parents[1]
resources: Path = root / 'App/Resources'
assets_root: Path = resources / 'TitleAssets'
assets_metadata: dict[str, object] = json.loads((resources / 'title-crabs.json').read_text(encoding='utf-8'))
entries: list[dict[str, object]] = assets_metadata['entries']
asset_manifest: dict[str, object] = json.loads((assets_root / 'manifest.json').read_text(encoding='utf-8'))
asset_rows: list[dict[str,object]] = asset_manifest['files']
assert asset_manifest['kind']=='native-title-codex-asset-set' and asset_manifest['fileCount']==66==len(asset_rows)
for asset_row in asset_rows:
  asset_path: Path = assets_root / str(asset_row['path'])
  asset_data: bytes = asset_path.read_bytes()
  assert len(asset_data)==asset_row['bytes']
  assert hashlib.sha256(asset_data).hexdigest()==asset_row['sha256']
project: str = (root / 'App/CrabNative.xcodeproj/project.pbxproj').read_text(encoding='utf-8')
main: str = (root / 'App/Sources/main.m').read_text(encoding='utf-8')
title: str = (root / 'App/Sources/NativeTitleViewController.m').read_text(encoding='utf-8')
home: str = (root / 'App/Sources/NativeHomeChrome.m').read_text(encoding='utf-8')
codex: str = (root / 'App/Sources/NativeCodexView.m').read_text(encoding='utf-8')
launcher: str = (root / 'App/Sources/NativeLauncherViewController.m').read_text(encoding='utf-8')
ui_tests: str = (root / 'App/UITests/NativeLauncherUITests.swift').read_text(encoding='utf-8')
plist: str = (resources / 'Info.plist').read_text(encoding='utf-8')
workflow: str = (root / '.github/workflows/ios.yml').read_text(encoding='utf-8')
plist_object: dict[str,object] = plistlib.loads(plist.encode('utf-8'))
assert plist_object['UIAppFonts']==['TitleAssets/SmileySans.ttf','TitleAssets/Inter.ttf']
assert 'NativeTitleViewController' in main and '[NativeTitleViewController new]' in main
for path in ['NativeTitleViewController.m','NativeHomeChrome.m','NativeCodexView.m']:
  assert f'path = "{path}";' in project
assert all(name in project for name in ['NativeTitleViewController.m','NativeHomeChrome.m','NativeCodexView.m','LiveCombatCore.c','LiveCombatCore.h'])
object_ids: list[str] = re.findall(r'(?m)^([A-F0-9]+) = \{',project)
assert all(len(identifier)==24 for identifier in object_ids)
assert len(object_ids) == len(set(object_ids))
reference_pattern: re.Pattern[str] = re.compile(r'(?m)^([A-F0-9]{24}) = \{isa = PBXFileReference;.*?path = "([^"]+)";')
references: dict[str, str] = {identifier: path for identifier, path in reference_pattern.findall(project)}
build_pattern: re.Pattern[str] = re.compile(r'(?m)^([A-F0-9]{24}) = \{isa = PBXBuildFile; fileRef = ([A-F0-9]{24});')
builds: dict[str, str] = dict(build_pattern.findall(project))
source_phase: str = re.search(r'(?ms)^[A-F0-9]{24} = \{isa = PBXSourcesBuildPhase;.*?\};', project).group(0)
resource_phase: str = re.search(r'(?ms)^[A-F0-9]{24} = \{isa = PBXResourcesBuildPhase;.*?\};', project).group(0)
source_paths: set[str] = {references[builds[item]] for item in re.findall(r'[A-F0-9]{24}', source_phase) if item in builds and builds[item] in references}
resource_paths: set[str] = {references[builds[item]] for item in re.findall(r'[A-F0-9]{24}', resource_phase) if item in builds and builds[item] in references}
assert {'main.m','NativeTitleViewController.m','NativeHomeChrome.m','NativeCodexView.m','LiveCombatCore.c'} <= source_paths
assert 'TitleAssets' in resource_paths
assert {'NativeTitleViewController.h','NativeTitleViewController.m','NativeHomeChrome.h','NativeHomeChrome.m','NativeCodexView.h','NativeCodexView.m','TitleAssets'} <= set(references.values())
assert 'TitleAssets' in project
assert all(framework in project for framework in ['UIKit.framework','Foundation.framework','CoreText.framework','ImageIO.framework','QuartzCore.framework'])
assert all((assets_root / str(entry['asset'])).is_file() for entry in entries)
for entry in entries:
  asset: Path = assets_root / str(entry['asset'])
  assert hashlib.sha256(asset.read_bytes()).hexdigest() == entry['sha256']
assert len(entries) == 52
for name in ['app.png','menu.png','run.png','search.png','settings.png','min.png','x.png','project.png','todowin.png','news.png','info.png','Inter.ttf','SmileySans.ttf']:
  assert (assets_root / name).is_file()
assert '<string>TitleAssets/Inter.ttf</string>' in plist
assert '<string>TitleAssets/SmileySans.ttf</string>' in plist
assert 'action==3' in title and '[strongSelf openCodexForIdentifier:@"ferris"]' in title
assert 'action==4' in title and '[strongSelf openContentLauncher]' in title
assert 'selectedIdentifier:identifier' in title
assert 'initWithEntries:(NSArray<NSDictionary *> *)entries seenIdentifiers:(NSSet<NSString *> *)seenIdentifiers selectedIdentifier:(NSString *)selectedIdentifier' in codex
assert '[self indexForIdentifier:_initialIdentifier]' in codex
assert 'NativeLauncherViewController' in title and 'startContentDownload' in launcher
assert 'action==' in title and '原生游戏运行时尚未完成，已阻止进入。' in title
assert 'setContentActive:NO' in title
assert 'codex.progress' in codex and 'codex.tile.' in codex and 'codex.close' in codex
assert 'hit==self?_backgroundButton:hit' in codex.replace(' ','')
assert '@"home.new-adventure"' in home
assert '@[@"kotlin",@"bun",@"ruby",@"python",@"wasm",@"ferris",@"typescript"]' in home
assert 'UIAccessibilityIsReduceMotionEnabled' in home
assert 'CGFloat width=MAX(44,CGRectGetWidth(visible));' in home and 'CGFloat height=MAX(44,CGRectGetHeight(visible));' in home
assert 'button convertRect:button.bounds toView:self' in home
assert 'CGFloat width=MAX(44,CGRectGetWidth(visible));' in codex and 'CGFloat height=MAX(44,CGRectGetHeight(visible));' in codex
assert 'actor.verticalVelocity=UIAccessibilityIsReduceMotionEnabled()?0:420;' in home
assert 'UIAccessibilityTraitNotEnabled' in codex
assert '第 %lu 项' in codex
assert home.count('[self updateSelectedMarker];') >= 4
iphone_scale: float = min(844 / 1366, 390 / 768)
assert max(44,41.14 * iphone_scale) == 44
assert max(44,65.8125 * iphone_scale) == 44
assert 'window.codex' in home
assert 'testFreshLaunchShowsNativeTitleAndCodex' in ui_tests
assert 'testUnverifiedContentRefusesNetworkDownloadAndDoesNotLaunch' in ui_tests
assert 'testRelaunchKeepsPlayableCampaignBlocked' in ui_tests
assert 'app.scrollViews.firstMatch' not in ui_tests
assert 'CGVector(dx: 0.185, dy: 0.88)' in ui_tests and 'CGVector(dx: 0.185, dy: 0.18)' in ui_tests
assert 'No IPA package/upload step' not in workflow
assert 'scripts/package.py' not in workflow
assert 'xcodebuild test' in workflow
print('native title/codex integration: app membership, 52 pinned catalog assets, blocked actions, accessibility hooks and UI cases are wired')

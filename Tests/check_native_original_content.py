from __future__ import annotations
import re
from pathlib import Path

root: Path = Path(__file__).resolve().parents[1]
manifest_path: Path = root / 'App/Resources/native-content-manifest.json'
manifest_text: str = manifest_path.read_text(encoding='utf-8')
required: set[str] = {
  'reference/cards.json',
  'reference/crabs.json',
  'reference/scenes.json',
  'reference/achievements.json',
  'reference/strings.json',
  'reference/flags.json',
  'original/packs/index-ffb0a4d1a1.json'
}
for content_path in required:
  assert f'"path": "{content_path}"' in manifest_text
reader: str = (root / 'App/Sources/NativeOriginalContent.m').read_text(encoding='utf-8')
reader_header: str = (root / 'App/Sources/NativeOriginalContent.h').read_text(encoding='utf-8')
reader_tests: str = (root / 'Tests/NativeOriginalContentTests.m').read_text(encoding='utf-8')
store: str = (root / 'App/Sources/NativeContentStore.m').read_text(encoding='utf-8')
launcher: str = (root / 'App/Sources/NativeLauncherViewController.m').read_text(encoding='utf-8')
title: str = (root / 'App/Sources/NativeTitleViewController.m').read_text(encoding='utf-8')
project_source: str = (root / 'App/CrabNative.xcodeproj/project.pbxproj').read_text(encoding='utf-8')
ci: str = (root / '.github/workflows/ios.yml').read_text(encoding='utf-8')
for token in ['openat(', 'O_NOFOLLOW', 'O_DIRECTORY', 'fstat(', 'S_ISREG', 'NativeOriginalContentMaximumJSONBytes']:
  assert token in reader
assert 'initWithVerifiedInstalledContentRootURL' in reader_header
assert 'intentional repeated scene id with distinct paths loads' in reader_tests
assert 'exact repeated pack record is retained' in reader_tests
assert 'conflicting duplicate pack metadata rejected' in reader_tests
assert len(re.findall(r'(?m)^static void test[A-Z]', reader_tests)) == 9
assert 'runtimeParityVerified' in store
assert store.count('!self.runtimeParityVerified') >= 2
assert 'completionBlockers' in launcher
assert 'startContentDownload' in launcher
assert 'initWithVerifiedInstalledContentRootURL' in launcher
assert 'remote media redistribution rights are not verified' in manifest_text
assert 'live 2.6 asset closure differs: 267 live paths are missing and 11 pinned-snapshot paths are stale' in manifest_text
assert 'installedContentRootURL' in launcher
assert 'NativeTitleViewController' in (root / 'App/Sources/main.m').read_text(encoding='utf-8')
assert 'NativeLauncherViewController' in title and '[strongSelf openContentLauncher]' in title
assert 'NativeGame' not in (root / 'App/Sources/main.m').read_text(encoding='utf-8')
for source_name in ['main.m','NativeLauncherViewController.m','NativeContentStore.m','NativeOriginalContent.m']:
  assert f'path = "{source_name}";' in project_source
assert 'path = "NativeGame.m";' not in project_source
assert 'path = "NativeStage.m";' not in project_source
assert 'path = "native-content-manifest.json";' in project_source
assert 'path = "NativeOriginalContentTests.m";' in project_source
assert 'path = "NativeContentStoreTests.m";' in project_source
assert 'clang -fobjc-arc -Wall -Wextra -Werror -I App/Sources -framework Foundation App/Sources/NativeOriginalContent.m Tests/NativeOriginalContentTests.m' in ci
assert 'Tests/check_live_content_closure.py' in ci
assert 'native-content-store-tests' in ci
store_tests: str = (root / 'Tests/NativeContentStoreTests.m').read_text(encoding='utf-8')
assert 'NSDictionary *info=@{' in store_tests
assert '@"CFBundleIdentifier"' in store_tests
assert 'NativeContentStore fixture tests passed without network access' in store_tests
assert 'file-set digest binds every file hash' in store_tests
assert 'makeManifestBundle(YES)' in store_tests
assert 'NativeOriginalContentTests.m' in project_source
assert 'NativeContentStoreTests.m' in project_source
injector: str = (root / 'scripts/add_ui_test_target.py').read_text(encoding='utf-8')
assert 'rstrip(",")' in injector
assert 'empty PBX list entries' in injector
assert 'path = NativeLauncherUITests.swift' in injector

assert 'Tests/check_live_content_closure.py' not in project_source
assert 'clang -fobjc-arc -Wall -Wextra -Werror -I App/Sources -framework Foundation App/Sources/NativeContentStore.m Tests/NativeContentStoreTests.m' in ci
assert 'scripts/package.py' not in ci
assert 'archivePath' not in ci
assert 'unsigned IPA' not in ci
assert 'NativeLauncher-simulator-ui-evidence' in ci
print('native content reader: 7 fixed tables, no-follow reads, 9 local fixtures, content gate remains reachable behind title UI, no IPA job')

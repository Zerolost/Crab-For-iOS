# Shared verification and release-lock rules

## Current workspace

Run from `/var/minis/workspace/Native/repository`.

- Baseline inventory generation: `python3 scripts/generate_live_item_manifest.py`
- Baseline gate: `python3 Tests/check_live_parity.py`
- Other available source/data gates: `python3 Tests/check_content.py`, `python3 Tests/check_original_catalog.py`, `python3 Tests/check_title_assets.py`, `python3 Tests/check_native_title_geometry.py`, `python3 Tests/check_native_original_flow.py`, `python3 Tests/check_assets.py`.
- Native C rule tests: `clang -std=c11 -Wall -Wextra -Werror -I App/Sources Tests/BattleTests.c -o /tmp/crab-battle-tests && /tmp/crab-battle-tests`; `clang -std=c11 -Wall -Wextra -Werror -I App/Sources App/Sources/RattleEngine.c Tests/RattleEngineTests.c -o /tmp/crab-rattle-tests && /tmp/crab-rattle-tests` (historical Rattle tests), and `clang -std=c11 -Wall -Wextra -Werror -IApp/Sources App/Sources/LiveCombatCore.c Tests/LiveCombatCoreTests.c -o /tmp/LiveCombatCoreTests && /tmp/LiveCombatCoreTests`. `node Tests/check_live_combat_replay.mjs` executes only hash-pinned `asm`/`hit`/`damage` source strings against the C nonlethal primitive using synthetic neutral fixtures. A PASS covers 15 supported differentials and 16 explicitly out-of-scope checks; this is a narrow source slice, not whole-game or device parity.
- Current launcher UI test: `App/UITests/NativeLauncherUITests.swift`; shared Xcode scheme: `CrabNative-UI`. `NativeFlowUITests.swift` belongs to the historical flow, not the current UI target. On a Mac with the matching simulator installed, run `xcodebuild test -project App/CrabNative.xcodeproj -scheme CrabNative-UI -destination 'platform=iOS Simulator,name=iPhone 16 Pro' -parallel-testing-enabled NO`. Not yet run on the current tree; do not report a pass.
- CI: `.github/workflows/ios.yml` configures static checks, the no-network Foundation executables in `Tests/NativeOriginalContentTests.m` and `Tests/NativeContentStoreTests.m`, Simulator evidence, and app compilation only. Inspect workflow diff before enabling any execution. No IPA package/upload step is allowed until Phase 5 gate closes.

## Latest rerun (2026-12-28)

- Passed in one serial run: 14 static/data checks: `check_live_content_closure.py`, `check_live_inventory_manifest.py`, `check_live_runtime_inventory.py`, `check_live_card_effect_audit.py`, `check_live_combat_core_source.py`, `check_native_title_integration.py`, `check_title_assets.py`, `check_native_title_geometry.py`, `check_ui_target_injector.py`, `check_native_content_provenance.py`, `check_native_content_manifest.py`, `check_full_native_content_manifest.py`, `check_native_original_content.py` and `check_live_parity.py`. The additional `check_live_local_candidate_map.py` passes separately: all 267 missing paths are tracked, 51 have candidates across 40 hashed files, and 0 have verified live-byte identity.
- `node Tests/check_live_combat_replay.mjs` passed with replay ID `live-combat-replay-v1-420caaee10922db3090d84c7efc53435`: source-vs-C event payload and state matched in 15 neutral supported fixtures; 16 out-of-scope statuses were characterized. It executed only pinned card/`hit`/`damage` source snippets with synthetic dependencies, not the full bundle or a live fight.
- Passed locally: strict Alpine clang `LiveCombatCoreTests.c`; freestanding iOS arm64 C syntax check and Mach-O arm64 object emission for `LiveCombatCore.c`. `CrabNative-UI` target repair, real file path, project/scheme references and injector idempotence passed. None of these compile UIKit/Objective-C or the full iOS app.
- Remote CI evidence: macOS run 52402940090 executed source gates; `NativeOriginalContentTests` passed, but `NativeContentStoreTests` failed at the strict manifest fixture. The diagnostic isolated `NativeContentStore.m` line 363, the file-set digest comparison. The canonical-byte fix is commit `31a90cb4dbf0d8ce6c8b861dd788ec8b1a4b99134bc8612f3e93e44161015ac2`; its run 52404088436 / check `162099647761` was cancelled before runner acquisition (`runner_id=0`, zero steps), so the fix remains unverified. There is no passing full App compile, Foundation Store suite, or Simulator evidence.

## Evidence labels

Record static/data tests, executable cross-compilation, Xcode compile, simulator UI execution, screenshots/frame sequences, and real-device installation separately. A local arm64 cross-build does not imply simulator or iOS-device runtime. A UI test source file does not imply it passed. Review raw XCTest attachments/xcresult when the remote workflow finishes.

## Release lock check

Before and after any integration change, inspect `.github/workflows/ios.yml` and verify no `scripts/package.py`, `.ipa` upload path or Release publication is invoked. Never run the historical `else/build_v08.py` or other IPA packager for this project while locked. Do not delete the old `Builds/0.8` artifact without the user's explicit request. Do not push or create releases.

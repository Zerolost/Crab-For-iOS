# Full native parity execution contract

## Launcher-only binary and GitHub content architecture

The iOS executable is a **native launcher plus native runtime shell**, not a bundled copy of the 455 MB game. At first launch it must fetch the complete game-content payload from the authorized, pinned GitHub source into the app sandbox, verify its pinned manifest, commit the update atomically, cache it for offline launches, and then run it through native UIKit/SceneKit (no WKWebView). The GitHub content includes the complete per-version data, scripts expressed as reviewed native data/configuration where appropriate, and all required assets; the app binary must not silently fall back to the sample Rattle campaign or to a partial embedded game when content is absent or invalid.

Current fixed-source verification: commit `f0b230de1929520aff5f9ed4a2a231f0dcc32eea` has tree SHA `5b8bc0ab022cb68e9450a8bbdc01d9c5926ca8a4`; a read-only GitHub tree/blob metadata comparison verified all 1,464 entries in the historic loose-content manifest. It does **not** match current live closure: 267 live paths are missing, 11 pinned-snapshot paths are stale, and cards/crabs/scenes/achievements/strings counts differ. No media bodies were fetched and no `.pak` was read/decrypted. Remote media rights are `not-verified`; transport remains disabled. The launcher refuses partial or historic-only content.

The earlier `/no WKWebView/` constraint remains in force. Full content is loaded into the native runtime; it is not a downloaded webpage hosted inside WebKit. The launcher UI and engine remain native, while changing/updating the full content package requires no new IPA. Do not issue another IPA while any parity row or device acceptance gate is open.

## Goal and release lock

Implement the native launcher/runtime until every reachable behavior of the pinned live game is accounted for and passes item-level verification. The homepage must never route into the historical Rattle demo as if that were the original campaign. Do not create, upload, publish, or deliver any IPA while any parity item remains open. v0.8 experiment sources are retained as old non-final history, but the IPA and its temporary build tree were removed. No current candidate IPA exists.

## Baseline precedence

1. Observed live page and loaded bundle in `Parity/live-2.6-title-elements.json` and `Parity/live-2.6-baseline.json` are the behavior baseline for the captured UI snapshot. Record its bundle SHA before using any table.
2. User-provided `source/live-2.6/` catalogs and pack index are evidence for that live bundle; they are not proof that a GitHub archive mirrors every runtime asset or scene.
3. The project records GitHub `xiaohuangbo/Rattle-vs-Rust-adventure` at commit `f0b230de1929520aff5f9ed4a2a231f0dcc32eea`; at the read-only observation, `HEAD` and `refs/heads/main` pointed there. This confirms that repository ref only, not equivalence to the separate live web bundle. Its local checkout includes the full `original/` tree measured at approximately 446.8 MiB. Keep any live/repository differences explicit.
4. In the sampled title, `2.6 / 227.8 MB` was observed downloaded / total preload UI, not an established release version. Online count and download progress are dynamic runtime state, not build constants.

## Per-item contract

Every visible element, action, state transition, data record, scene line/action, failure path, and required asset must have a stable ID, baseline source/hash, original precondition and observable result, native owner, test/replay evidence, screenshot or animation-sequence evidence where visual, and explicit status. Use only `not-inventoried`, `not-ported`, `implemented-unverified`, `matched`, `blocked`, or `not-applicable`. No wildcard, representative item, or matching aggregate count passes a row. Current historic and live counts remain separate namespaces.

A row may become `matched` only after: exact data/logic comparison on all inputs and edge cases; native runtime exercise on the relevant iOS surface; stable-state screenshot and timed animation/transition comparison using the pinned matching baseline; accessibility/Reduce Motion, rotation/safe-area and failure/offline checks where applicable. A compiled ARM64 executable is not an iOS runtime pass. No scene is complete while its renderer/media/timing/actions differ.

## Phases and gates

### 0 · GitHub feed, launcher contract and complete inventory
- Preserve and label all already-dirty work; no reset, force, push, or deleting existing evidence.
- Verify the authorized GitHub repository/ref and whether it publishes a complete native data/assets bundle. If not, design a reproducible release bundle/build pipeline sourced from that repository; do not substitute the historical checkout or a hand-copied partial snapshot.
- Define a versioned, signed-or-pinned content manifest; native launcher states (cold, fetching, verifying, installing, ready, offline, stale, error, rollback); sandbox layout; safe extraction; atomic install; cache/rollback and progress/cancellation semantics.
- Build the exhaustive live source-ID and screen-state matrix; keep historic IDs separate.
- Gate: a clean native launcher can resolve and verify the complete GitHub payload and open a native runtime entry point; all unknowns remain visibly open.

### 1 · Native surface and state inventory
- Home/title, all rails/window controls, notices, menu, chapters/unlock, all four live codex categories, achievements, settings, preload, account and multiplayer.
- Each view has an explicit state owner, persistence policy, public accessibility IDs and transition/failure contract before controller wiring.
- Gate: each reachable UI state/action has a matching-surface test; no unsupported action silently succeeds or enters another game.

### 2 · Campaign, simulation and progress
- Map/node order and availability; seeds/RNG and deterministic replay; all cards/effects/targets/status/passives; all enemies/intent/turns; events/rewards/relics; all scenes, lines, speakers and scripted actions; win/loss/continue/unlock/achievement/save/migration behavior.
- Historical counts (335 cards, 140 crab-like records, 129 scenes, 17 historical achievements) and live counts/tables are tracked separately. Execute source-to-native golden traces; do not add unverified cards/scenes to the playable surface.
- Gate: every source ID and state transition has a passing differential/replay case plus lifecycle and corrupt/outdated save tests.

### 3 · Renderer, assets, audio and platform integration
- Every scene model/material/texture/light/camera/animation/VFX/UI plane, font, image, audio/video cue, timing, pause/resume/interruption, localization and accessibility behavior.
- Only assets already provided by the user/local authorized source may be reused. Do not fetch protected audio or synthesize/reconstruct music; if rights or a source asset is uncertain, mark blocked and ask rather than substituting.
- Gate: exact asset inventory and hashes, resource conversion evidence, same-device screenshot/frame-sequence comparison and performance/memory limits on supported devices.

### 4 · Cross-surface acceptance and release gate
- Full clean run on the supported iOS version matrix; VoiceOver, Reduce Motion, safe area/rotation, foreground/background, weak/offline/network errors, account/multiplayer behavior where reachable, restore/reinstall and saved progress.
- Every applicable row is `matched`; no `not-inventoried`, `not-ported`, `implemented-unverified`, or unresolved `blocked` rows; run all test suites and inspect raw UI screenshots/recordings.
- Only after this gate may an IPA be packaged or handed to the user. Until then build/test source or executable artifacts only and never hand over an IPA.

## Parallel work ownership

- Parent owns baseline contract, shared controller/state integration, manifest, all final acceptance, and release lock.
- Delegates receive disjoint view/module/report paths. They must not modify `NativeGame.m`, the Xcode target generator or another delegate's paths without parent assignment. Report exact source evidence and failed/not-run tests. Parent reviews all code/diffs and reruns gates.
- No commit, push, release, deployment or public distribution unless the user separately asks.

## Current checkpoint

The 5,612-item ledger now marks 29 title UI rows `implemented-unverified`; a separate hash-checked runtime literal ledger contains 130 static source rows and remains partial. Fourteen static/data checks passed, and a 31-fixture differential replay matched a narrow `asm`/`hit`/`damage` nonlethal slice only. The new title/codex shell preserves sampled visible order, adds screen-space 44pt tap regions and Reduce Motion behavior, and keeps unported actions blocked. The 1,464-file historical manifest still differs from live by 267 paths; media rights and runtime parity remain unresolved. Freestanding C emits a Mach-O arm64 object, but the Apple SDK/`xcodebuild` is absent, so the Objective-C App, XCTest, Simulator and device gates remain unverified. No IPA was produced.

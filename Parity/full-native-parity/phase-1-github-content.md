# Phase 1 — GitHub payload and native launcher

[← Overview](overview.md)

## Goal

Implement the bootstrap/update/cache boundary independently of the game renderer. The native app reads an immutable content descriptor, retrieves the full pinned GitHub payload, verifies all expected paths and hashes in a staging sandbox, atomically activates it, and opens the native runtime entry point. The runtime shell—not content pages in a WebView—owns display and interaction.

## Current prerequisite and source decision

The fixed candidate is public `xiaohuangbo/Rattle-vs-Rust-adventure@f0b230de1929520aff5f9ed4a2a231f0dcc32eea`. The local checkout has no `.git` metadata, but a read-only GitHub tree/blob comparison now verifies every entry in the **historic** 1,464-file native loose-content manifest. This does not authenticate equivalence to the separately captured live bundle SHA `2422eaf118ec439acdc531418da7818b08187fa9b0c2876fd47e68d7586b273b`. `live-2.6-github-content-diff.json` records 267 live-only paths, 11 snapshot-only paths, and table-count mismatches. `perFileRemoteIdentityVerified=true` is only a source identity result; `remoteDeliveryAuthorized=false`, `runtimeParityVerified=false`, and `transport.enabled=false`. The app makes no request.

Do not transfer a whole-repository codeload archive. The current manifest tracks 287 local audio/video paths and includes no `.pak` bytes; the store blocks every request until media rights, live closure and runtime parity are resolved. Do not read keys or decrypt/unpack encrypted `.pak` files. The live gap report also has 73 missing non-media paths; copying the fixed snapshot does not solve them. Publishing any dedicated GitHub content release requires separate authorization. Do not embed GitHub credentials.

## Proposed contract

- `NativeContentDescriptor`: immutable `sourceRepository`, full commit SHA, schema version, runtime min/max, indexed authorized files `{relativePath, bytes, sha256, role, mediaRightsStatus}` and content totals. Music/audio cannot be in the online allowlist until authorized through a permitted source.
- `NativeContentInstallState`: `missing`, `checking`, `downloading(received,total)`, `staging`, `verifying(path)`, `ready(revision)`, `offlineReady(revision)`, `failed(code,retryable)`, `cancelled`, `rollingBack(revision)`. State is owned by one content-store actor/service; UIKit observes state and does not mutate files.
- `NativeContentStore`: versioned sandbox `Content/Staging/<revision>` and `Content/Versions/<revision>`, active pointer written only after every invariant validates, prior revision preserved on failure. It remains locked on the current manifest and exposes a read-only root only after source, closure, full file integrity and runtime-parity checks pass.
- Every manifest path is normalized and root-bounded; duplicate paths, non-allowlisted extensions, invalid byte/hash/count fields, blocked media and unsafe path components fail validation. No archive or `.pak` extractor exists and none is permitted for these protected packs.
- Retry resumes only by reusing already size/hash-verified staging files; no HTTP byte-range resume or background download is implemented. On failure the verified active record remains untouched. No verified cache + offline means an actionable error, never a partial game.
- UI exposes exact progress/error/retry/cancel/offline-ready semantics. When content revision changes but app runtime is incompatible, show an update-required state rather than loading it.

## Work ownership and dependencies

The content-store and table-reader source remain behind the app's native title/codex shell; the title/codex UI now routes to the content verifier without bypassing authorization. Parent owns shared manifest, controller wiring, project generator, CI and release lock. The current Objective-C target has not compiled in this shell and is not accepted as complete. No delegate may create IPA or edit another owned path without assignment.

## Acceptance

- Pure tests: valid allowlisted file set and deterministic concurrent downloads; every path traversal/link/duplicate/overflow/hash/schema/runtime/rights-denied case; cancellation at each state; partial cleanup; low-space simulation; interrupted resume; crash before/after pointer swap; rollback; no-network launch.
- End-to-end simulator: first launch → verified progress → activate → native home; kill during file download; relaunch online/offline; corrupt cache; update to a second allowed revision; keep prior version until success.
- File audit: only exact authorized manifest entries; no paths outside app container; all size/hashes match. Local music/video copies exist but remote redistribution rights remain unverified, so remote transport must remain disabled. Do not decrypt `.pak` files. This is not the same as saying local audio is missing.
- Gate: runtime has a read-only verified content root and first run is tested on an actual iOS simulator; unit tests alone do not pass phase.

## Current status

- `main.m` launches `NativeTitleViewController`, the active native title/codex shell. The title's preload row presents `NativeLauncherViewController` for content inspection; its retry control can only send requests if every gate passes. There is no route to the legacy demo or unverified game runtime.
- Current manifest is schema 2 with 1,464 hash-pinned native-content records; the fixed GitHub commit/tree/blob identities are verified. It includes 287 local media files. Because remote media rights are not verified and runtime parity is false, `remoteDeliveryAuthorized=false`, `transport.enabled=false`, `runtimeParityVerified=false`. The store rejects transfer, activation, offline launch and runtime loading. No network request occurred.
- The prior syntax check covered schema 1. The shell reset removed iOS SDK files; reinstall attempts failed with GitHub TLS EOF/reset, so current schema-2 Objective-C changes are **not recompiled**. Python data/closure tests passed. XCUITest and real-device runtime tests have not run.
- Phase remains blocked until media rights, live/source feature differences, native runtime semantics/rendering, and failure/offline tests pass. No IPA is permitted.

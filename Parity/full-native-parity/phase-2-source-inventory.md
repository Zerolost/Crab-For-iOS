# Phase 2 — Live source matrix and complete inventory

[← Overview](overview.md)

## Goal

Turn all observed live behavior and the selected GitHub snapshot into separate, complete, stable-ID manifests. Reconcile them without silently treating a historical source as the current live release.

## Inputs

- `Parity/live-2.6-title-elements.json`, `Parity/live-2.6-codex.json`, `Parity/live-2.6-baseline.json` and captured screenshots.
- `../source/live-2.6/` captured live bundles/pack index plus its typed catalog extract. Bundle SHA is pinned in the title manifest.
- Fixed GitHub content candidate `f0b230de1929520aff5f9ed4a2a231f0dcc32eea` and provided local checkout `../source/Rattle-vs-Rust-adventure-main/`.

## Deliverables

1. Current-live inventory by element/action/state/data ID: all 29 home elements, codex/achievement tables, full scene/dialogue/cast/action records, every current card/effect/target/status, enemy, node/map, event/reward/relic, setting, account/network flow, persistence key, dynamic value, resource pack/file and failure path.
2. Separate historical snapshot inventory by its own stable IDs. Record every matching, missing, changed or not-observable entry against live; include source path and commit/ref.
3. A content-pack build script and deterministic descriptor candidate (only after current snapshot comparison). No data row is accepted via representative samples or matching totals alone.
4. Evidence fields per row: baseline/ref SHA, precondition, observable behavior, parent/owner module, native status, model/differential test, runtime surface, image/frame-sequence evidence, unresolved note.

## Status rules

Only `not-inventoried`, `not-ported`, `implemented-unverified`, `matched`, `blocked`, `not-applicable`. A name/description match is not behavior parity. A pack path present in a list is not proof that bytes, materials, timing or runtime use are correct. Historical counts and live counts are separate namespaces.

`Parity/live-2.6-item-manifest.json` now contains 5,612 reproducible partial ledger rows, not exhaustive behavior: 29 UI, 114 codex records, 61 achievements, 102 scenes, 458 dialogue lines, 57 cast rows, 156 action fields, 271 card records, 118 crab/entity rows, 1,970 string entries, 4 flag groups, 467 pack rows and 1,713 asset paths. The 29 title UI rows are now `implemented-unverified`: native title/codex views and verified local UI assets are in the active target, but Simulator and visual/timing acceptance have not run. All other 5,583 rows remain `not-ported`. The 61 achievement rows preserve exact pinned-bundle source-entry slices and per-slice SHA-256, but no trigger or unlock behavior is implemented. A separate `Parity/live-runtime-inventory.json` now captures 130 hash-checked source-literal rows across battle-event, run-state, flags, save/cloud keys, UI components, storage keys, API route templates and run modes; all are `not-ported` and the family list is still partial. State machines, behavior oracles, enemy/map/event/relic IDs and failure paths remain incomplete. `live-2.6-github-content-diff.json` makes the 267-path asset gap and historical/live table-count mismatches explicit.

## Ownership and acceptance

Inventory/content analyzers may write disjoint scripts/reports. Parent alone merges the root manifest or revises shared IDs/contracts. Every generator must be deterministic from pinned inputs, fail on duplicate IDs/missing files/hash drift, and refuse to promote a status.

Gate: independent source-to-inventory counts and hashes reconcile to every provided live table and resource path; unknowns remain explicitly listed; live-vs-GitHub delta has zero unaccounted items; all data formats have schema/version and provenance. Until this gate closes, no item or phase may be declared complete and no IPA is allowed.

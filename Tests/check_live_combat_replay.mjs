import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { tmpdir } from 'node:os';
import { spawnSync } from 'node:child_process';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const contractPath = join(root, 'Parity/live-combat-source-contract.json');
const headerPath = join(root, 'App/Sources/LiveCombatCore.h');
const corePath = join(root, 'App/Sources/LiveCombatCore.c');
const driverPath = join(root, 'Tests/LiveCombatReplayDriver.c');
const expectedBundleHash = '2422eaf118ec439acdc531418da7818b08187fa9b0c2876fd47e68d7586b273b';
const expectedPlayHash = '15c9735fc796c1000b369911ff9a982bfa28ecdc2c5685b04ecb695adfe32a0d';
const expectedHitHash = '018eadbd36171e76af58a0419009b7fa5202beb50f3aeb712f1c1882490f1ef8';
const expectedDamageHash = '30dd3595ed22f2c42d4bb15eb1558ebdd1c252181fd9d630e7a6d563ec09a83f';
const featureBits = Object.freeze({
  negativeCard: 1,
  outgoingModifiers: 2,
  vulnerability: 4,
  dodge: 8,
  nondefaultOptions: 16,
  ultra: 32,
  shell: 64,
  thorns: 128,
  targetHooks: 256
});

const sha256 = (value) => createHash('sha256').update(value, 'utf8').digest('hex');
const readJson = (path) => JSON.parse(readFileSync(path, 'utf8'));
const fail = (message) => { throw new Error(message); };
const requireValue = (condition, message) => { if (!condition) fail(message); };
const nextSeed = (value) => {
  let next = value >>> 0;
  next ^= (next << 13) >>> 0;
  next ^= next >>> 17;
  next ^= (next << 5) >>> 0;
  return next >>> 0;
};
const targetIdFor = (seed) => `target-${seed.toString(16).padStart(8, '0')}`;

const contract = readJson(contractPath);
requireValue(contract.schemaVersion === 1, 'contract schemaVersion mismatch');
requireValue(contract.kind === 'captured-live-combat-source-contract', 'contract kind mismatch');
requireValue(contract.sourceRelativePath === 'source/live-2.6/game.js', 'contract source path mismatch');
requireValue(contract.sourceBundleSha256 === expectedBundleHash, 'contract source bundle hash mismatch');
requireValue(contract.runtimeSemanticsPorted === false, 'contract runtimeSemanticsPorted must remain false');
requireValue(contract.card?.id === 'asm', 'contract card id mismatch');
requireValue(contract.card?.play === '(e,t)=>e.hit(t.target,t.n.dmg)', 'contract card play mismatch');
requireValue(contract.card?.damage === 38, 'contract card damage mismatch');
requireValue(contract.card?.playSha256 === expectedPlayHash, 'contract card play hash mismatch');
requireValue(contract.methods?.hit?.sha256 === expectedHitHash, 'contract hit hash mismatch');
requireValue(contract.methods?.damage?.sha256 === expectedDamageHash, 'contract damage hash mismatch');

const playSource = contract.card.play;
const hitSource = contract.methods.hit.source;
const damageSource = contract.methods.damage.source;
requireValue(sha256(playSource) === expectedPlayHash, 'card play bytes do not match pinned hash');
requireValue(sha256(hitSource) === expectedHitHash, 'hit bytes do not match pinned hash');
requireValue(sha256(damageSource) === expectedDamageHash, 'damage bytes do not match pinned hash');
requireValue(hitSource.includes('outgoing(t)'), 'hit source contract token missing');
requireValue(hitSource.includes('this.damage(e,n,{kind:`hit`})'), 'hit source damage call missing');
requireValue(damageSource.includes('Math.min(e.block,t)'), 'damage source block rule missing');
requireValue(damageSource.includes('this.stats.dealt+=c'), 'damage source dealt rule missing');
requireValue(damageSource.includes('e.def.damaged?.'), 'damage source target hook rule missing');
const header = readFileSync(headerPath, 'utf8');
const core = readFileSync(corePath, 'utf8');
requireValue(header.includes('live_combat_apply_nonlethal_damage') && core.includes('live_combat_apply_nonlethal_damage'), 'C resolved nonlethal entry is missing');

const compileArrow = (source) => Function(`"use strict"; return (${source});`)();
const compileMethod = (name, source) => Function(`"use strict"; return ({${source}}).${name};`)();
const play = compileArrow(playSource);
const hit = compileMethod('hit', hitSource);
const damage = compileMethod('damage', damageSource);

const explicitFixtures = [
  { name: 'hit-zero-resolved', seed: 0x10000001, mode: 'hit', damage: 0, hp: 120, block: 7, dealt: 0 },
  { name: 'asm-play-zero-hp-loss-full-block', seed: 0x10000002, mode: 'play', damage: 38, hp: 120, block: 38, dealt: 0 },
  { name: 'asm-play-full-block-overage', seed: 0x10000003, mode: 'play', damage: 38, hp: 120, block: 91, dealt: 0 },
  { name: 'asm-play-partial-defense', seed: 0x10000004, mode: 'play', damage: 38, hp: 120, block: 7, dealt: 0 },
  { name: 'asm-play-no-defense', seed: 0x10000005, mode: 'play', damage: 38, hp: 120, block: 0, dealt: 0 },
  { name: 'asm-play-preexisting-dealt', seed: 0x10000006, mode: 'play', damage: 38, hp: 120, block: 7, dealt: 23 },
  { name: 'asm-play-synthetic-upgrade', seed: 0x10000007, mode: 'play', damage: 39, hp: 120, block: 7, dealt: 5 },
  { name: 'hit-one-point-edge', seed: 0x10000008, mode: 'hit', damage: 1, hp: 2, block: 1, dealt: 11 },
  { name: 'hit-near-lethal-nonlethal', seed: 0x10000009, mode: 'hit', damage: 38, hp: 39, block: 0, dealt: 17 }
];

const seededFixtures = [0x2a11ce01, 0x2a11ce02, 0x2a11ce03, 0x2a11ce04, 0x2a11ce05, 0x2a11ce06].map((seed, index) => {
  const first = nextSeed(seed);
  const second = nextSeed(first);
  const third = nextSeed(second);
  const damages = [0, 1, 2, 37, 38, 39, 64];
  const damageValue = damages[first % damages.length];
  const blockValue = [0, 1, 7, damageValue, damageValue + 5][second % 5];
  const fullValue = Math.max(0, damageValue - blockValue);
  return {
    name: `seeded-${index + 1}`,
    seed,
    mode: index % 2 === 0 ? 'play' : 'hit',
    damage: damageValue,
    hp: fullValue + 1 + (third % 160),
    block: blockValue,
    dealt: second % 101
  };
});

const fixtures = [...explicitFixtures, ...seededFixtures].map((fixture) => ({
  ...fixture,
  targetId: targetIdFor(fixture.seed),
  alive: true,
  over: false,
  features: 0
}));

const replaySpec = {
  schemaVersion: 1,
  card: { id: contract.card.id, damage: contract.card.damage, playSha256: expectedPlayHash },
  methods: { hitSha256: expectedHitHash, damageSha256: expectedDamageHash },
  fixtures: fixtures.map(({ name, seed, mode, damage, hp, block, dealt }) => ({ name, seed, mode, damage, hp, block, dealt }))
};
const replayId = `live-combat-replay-v1-${sha256(JSON.stringify(replaySpec)).slice(0, 32)}`;

const forbiddenDependency = (name) => () => fail(`unexpected source dependency: ${name}`);
const runSource = (fixture) => {
  const events = [];
  const target = {
    i: fixture.targetId,
    hp: fixture.hp,
    maxHp: fixture.hp,
    block: fixture.block,
    alive: fixture.alive,
    st: { vuln: false, dodge: false, shell: 0, thorns: 0, lunge: 0 },
    def: { ultra: false, modify: undefined, cracked: undefined, broken: undefined, damaged: undefined, attacked: undefined, cheater: false }
  };
  const engine = {
    cur: { card: { neg: false }, def: { kw: [] } },
    over: fixture.over,
    stats: { dealt: fixture.dealt },
    outgoing: (value) => value,
    rng: () => 1,
    emit: (name, payload) => { events.push({ name, payload: Object.assign({}, payload) }); },
    heal: forbiddenDependency('heal'),
    enemyHit: forbiddenDependency('enemyHit'),
    setIntent: forbiddenDependency('setIntent'),
    status: forbiddenDependency('status'),
    memcpy: forbiddenDependency('memcpy'),
    die: forbiddenDependency('die')
  };
  engine.hit = (...args) => hit.apply(engine, args);
  engine.damage = (...args) => damage.apply(engine, args);
  if (fixture.mode === 'play') {
    play.call(engine, engine, { target, n: { dmg: fixture.damage } });
  } else {
    hit.call(engine, target, fixture.damage);
  }
  return {
    target,
    stats: engine.stats,
    over: engine.over,
    events
  };
};

const compileNativeDriver = () => {
  const directory = mkdtempSync(join(tmpdir(), 'crab-live-combat-replay-'));
  const binary = join(directory, 'LiveCombatReplayDriver');
  const compiler = process.env.CC || 'gcc';
  const args = ['-std=c11', '-Wall', '-Wextra', '-Werror', '-pedantic', '-I', join(root, 'App/Sources'), corePath, driverPath, '-o', binary];
  const build = spawnSync(compiler, args, { encoding: 'utf8' });
  if (build.error) {
    rmSync(directory, { recursive: true, force: true });
    fail(`C replay driver compiler unavailable: ${build.error.message}`);
  }
  if (build.status !== 0) {
    const stderr = (build.stderr || '').trim();
    rmSync(directory, { recursive: true, force: true });
    fail(`C replay driver compilation failed: ${stderr || `exit ${build.status}`}`);
  }
  return { directory, binary, compiler };
};

const runNative = (binary, fixture) => {
  const args = [String(fixture.hp), String(fixture.block), String(fixture.dealt), String(fixture.damage), fixture.alive ? '1' : '0', fixture.over ? '1' : '0', String(fixture.features)];
  const execution = spawnSync(binary, args, { encoding: 'utf8' });
  if (execution.error) {
    fail(`native replay driver failed for ${fixture.name}: ${execution.error.message}`);
  }
  if (execution.status !== 0) {
    fail(`native replay driver exited ${execution.status} for ${fixture.name}: ${(execution.stderr || '').trim()}`);
  }
  const output = (execution.stdout || '').trim();
  requireValue(output.length > 0, `native replay driver returned no output for ${fixture.name}`);
  return JSON.parse(output);
};

const supportedResult = (fixture, native) => {
  const source = runSource(fixture);
  requireValue(source.events.length === 1 && source.events[0].name === 'hit', `source emitted unexpected events for ${fixture.name}`);
  requireValue(native.status === 'APPLIED', `native status ${native.status} is not APPLIED for ${fixture.name}`);
  const sourceEvent = source.events[0].payload;
  const nativeEvent = {
    i: fixture.targetId,
    n: native.hpLost,
    full: native.fullDamage,
    blocked: native.blockAbsorbed,
    kind: 'hit'
  };
  const sourceState = {
    hp: source.target.hp,
    block: source.target.block,
    dealt: source.stats.dealt,
    alive: source.target.alive,
    over: source.over
  };
  const nativeState = {
    hp: native.hp,
    block: native.block,
    dealt: native.dealt,
    alive: native.alive,
    over: native.over
  };
  const eventPayloadMatch = JSON.stringify(sourceEvent) === JSON.stringify(nativeEvent);
  const stateMatch = JSON.stringify(sourceState) === JSON.stringify(nativeState);
  assert.equal(sourceEvent.i, fixture.targetId);
  assert.equal(sourceEvent.kind, 'hit');
  return {
    name: fixture.name,
    seed: `0x${fixture.seed.toString(16).padStart(8, '0')}`,
    mode: fixture.mode,
    input: { damage: fixture.damage, hp: fixture.hp, block: fixture.block, dealt: fixture.dealt },
    sourceEventPayload: sourceEvent,
    nativeEventPayload: nativeEvent,
    sourceState,
    nativeState,
    eventPayloadMatch,
    stateMatch,
    pass: eventPayloadMatch && stateMatch
  };
};

const outOfScopeFixtures = [
  { name: 'lethal-resolved-damage', reason: 'post-block damage is lethal; C entry deliberately excludes full hit and death', hp: 31, block: 7, dealt: 2, damage: 38, alive: true, over: false, features: 0, expectedStatus: 'UNSUPPORTED' },
  { name: 'negative-resolved-damage', reason: 'negative resolved damage is not a source hit', hp: 20, block: 4, dealt: 2, damage: -9, alive: true, over: false, features: 0, expectedStatus: 'NO_OP' },
  { name: 'dead-target', reason: 'dead target is outside the live hit path', hp: 0, block: 0, dealt: 0, damage: 1, alive: false, over: false, features: 0, expectedStatus: 'NO_OP' },
  { name: 'combat-already-over', reason: 'over combat is outside the live hit path', hp: 20, block: 0, dealt: 0, damage: 1, alive: true, over: true, features: 0, expectedStatus: 'NO_OP' },
  { name: 'invalid-zero-hp-alive', reason: 'zero HP while alive is invalid state', hp: 0, block: 0, dealt: 0, damage: 1, alive: true, over: false, features: 0, expectedStatus: 'INVALID_STATE' },
  { name: 'invalid-negative-block', reason: 'negative target block is invalid state', hp: 20, block: -1, dealt: 0, damage: 1, alive: true, over: false, features: 0, expectedStatus: 'INVALID_STATE' },
  { name: 'feature-outgoing-modifier', reason: 'outgoing resolution is not the resolved-damage C entry', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.outgoingModifiers, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-vulnerability', reason: 'vulnerability resolution is not the resolved-damage C entry', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.vulnerability, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-dodge', reason: 'dodge and RNG are outside neutral supported domain', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.dodge, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-nondefault-options', reason: 'sure/aoe/pure options are outside the neutral default call', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.nondefaultOptions, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-ultra', reason: 'ultra defense emits nohurt instead of the ordinary hit payload', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.ultra, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-shell', reason: 'shell has an additional event and defense mutation', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.shell, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-thorns', reason: 'thorns invokes a post-hit enemy hook', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.thorns, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-target-hooks', reason: 'target hooks are outside the neutral no-hook fixture', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.targetHooks, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-negative-card', reason: 'negative card invokes heal/negative event path', hp: 120, block: 7, dealt: 0, damage: 38, alive: true, over: false, features: featureBits.negativeCard, expectedStatus: 'UNSUPPORTED' },
  { name: 'feature-int64-dealt-overflow', reason: 'native int64 dealt counter would overflow', hp: 20, block: 0, dealt: '9223372036854775807', damage: 1, alive: true, over: false, features: 0, expectedStatus: 'OVERFLOW' }
];

const runOutOfScope = (driver, fixture) => {
  const native = runNative(driver, fixture);
  const pass = native.status === fixture.expectedStatus;
  return {
    name: fixture.name,
    reason: fixture.reason,
    input: { damage: fixture.damage, hp: fixture.hp, block: fixture.block, dealt: fixture.dealt, alive: fixture.alive, over: fixture.over, features: fixture.features },
    expectedNativeStatus: fixture.expectedStatus,
    nativeStatus: native.status,
    nativeState: { hp: native.hp, block: native.block, dealt: native.dealt, alive: native.alive, over: native.over },
    pass
  };
};

const main = () => {
  const driver = compileNativeDriver();
  try {
    const supported = fixtures.map((fixture) => supportedResult(fixture, runNative(driver.binary, fixture)));
    const outOfScope = outOfScopeFixtures.map((fixture) => runOutOfScope(driver.binary, fixture));
    const supportedPassed = supported.filter((item) => item.pass).length;
    const outOfScopePassed = outOfScope.filter((item) => item.pass).length;
    const result = supportedPassed === supported.length && outOfScopePassed === outOfScope.length ? 'PASS' : 'FAIL';
    const report = {
      result,
      replayId,
      contract: {
        sourceRelativePath: contract.sourceRelativePath,
        sourceBundleSha256: contract.sourceBundleSha256,
        sourceBundleRead: false,
        cardId: contract.card.id,
        cardDamage: contract.card.damage,
        playSha256: expectedPlayHash,
        hitSha256: expectedHitHash,
        damageSha256: expectedDamageHash
      },
      execution: {
        sourceMethods: ['card.play', 'hit', 'damage'],
        sourceScope: 'contract method strings only',
        engineDependencies: 'synthetic neutral outgoing, target and no-op hooks',
        nativeEntry: 'live_combat_apply_nonlethal_damage with resolved nonlethal damage',
        onlineActivity: false,
        ipaBuilt: false
      },
      supported: {
        caseCount: supported.length,
        passed: supportedPassed,
        cases: supported
      },
      outOfScope: {
        caseCount: outOfScope.length,
        characterized: outOfScopePassed,
        cases: outOfScope
      },
      summary: {
        sourceNativeDifferential: supportedPassed === supported.length,
        outOfScopeCharacterization: outOfScopePassed === outOfScope.length,
        totalExecutedFixtures: supported.length + outOfScope.length
      }
    };
    console.log(JSON.stringify(report, null, 2));
    if (result !== 'PASS') {
      process.exitCode = 1;
    }
  } finally {
    rmSync(driver.directory, { recursive: true, force: true });
  }
};

try {
  main();
} catch (error) {
  const message = error instanceof Error ? error.message : String(error);
  console.error(`FAILED: ${message}`);
  process.exitCode = 1;
}

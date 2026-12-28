#include "LiveCombatCore.h"
#include <assert.h>
#include <stdint.h>

static bool same_state(LiveCombatState left, LiveCombatState right) {
  return left.hp == right.hp && left.block == right.block && left.dealt == right.dealt && left.alive == right.alive && left.over == right.over && left.unsupported_features == right.unsupported_features;
}

static bool empty_result(LiveCombatHitResult result) {
  return !result.emitted_hit && result.hp_lost == 0 && result.block_absorbed == 0 && result.full_damage == 0;
}

int main(void) {
  LiveCombatState state = {120, 7, 0, true, false, 0};
  LiveCombatHitResult result = {false, 0, 0, 0};
  assert(live_combat_apply_nonlethal_damage(&state, 38, &result) == LIVE_COMBAT_APPLIED);
  assert(state.hp == 89 && state.block == 0 && state.dealt == 31 && state.alive);
  assert(result.emitted_hit && result.hp_lost == 31 && result.block_absorbed == 7 && result.full_damage == 31);

  state = (LiveCombatState){120, 40, 0, true, false, 0};
  assert(live_combat_apply_nonlethal_damage(&state, 38, &result) == LIVE_COMBAT_APPLIED);
  assert(state.hp == 120 && state.block == 2 && state.dealt == 0 && state.alive);
  assert(result.emitted_hit && result.hp_lost == 0 && result.block_absorbed == 38 && result.full_damage == 0);

  state = (LiveCombatState){20, 4, 0, true, false, 0};
  assert(live_combat_apply_nonlethal_damage(&state, -9, &result) == LIVE_COMBAT_NO_OP);
  assert(state.hp == 20 && state.block == 4 && state.dealt == 0 && state.alive);
  assert(empty_result(result));

  state = (LiveCombatState){20, 4, 0, true, false, 0};
  assert(live_combat_apply_nonlethal_damage(&state, 0, &result) == LIVE_COMBAT_APPLIED);
  assert(state.hp == 20 && state.block == 4 && state.dealt == 0 && state.alive);
  assert(result.emitted_hit && result.hp_lost == 0 && result.block_absorbed == 0 && result.full_damage == 0);

  state = (LiveCombatState){0, 0, 0, false, false, LIVE_COMBAT_FEATURE_SHELL};
  LiveCombatState before = state;
  assert(live_combat_apply_nonlethal_damage(&state, 38, &result) == LIVE_COMBAT_NO_OP);
  assert(same_state(state, before) && empty_result(result));

  state = (LiveCombatState){20, 3, 1, true, true, LIVE_COMBAT_FEATURE_DODGE};
  before = state;
  assert(live_combat_apply_nonlethal_damage(&state, 38, &result) == LIVE_COMBAT_NO_OP);
  assert(same_state(state, before) && empty_result(result));

  const uint32_t features[] = {
    LIVE_COMBAT_FEATURE_NEGATIVE_CARD,
    LIVE_COMBAT_FEATURE_OUTGOING_MODIFIERS,
    LIVE_COMBAT_FEATURE_VULNERABILITY,
    LIVE_COMBAT_FEATURE_DODGE,
    LIVE_COMBAT_FEATURE_NONDEFAULT_OPTIONS,
    LIVE_COMBAT_FEATURE_ULTRA,
    LIVE_COMBAT_FEATURE_SHELL,
    LIVE_COMBAT_FEATURE_THORNS,
    LIVE_COMBAT_FEATURE_TARGET_HOOKS,
    UINT32_C(1) << 31
  };
  for (unsigned index = 0; index < sizeof(features) / sizeof(features[0]); index++) {
    state = (LiveCombatState){120, 7, 2, true, false, features[index]};
    before = state;
    assert(live_combat_apply_nonlethal_damage(&state, 38, &result) == LIVE_COMBAT_UNSUPPORTED);
    assert(same_state(state, before) && empty_result(result));
  }

  state = (LiveCombatState){31, 7, 2, true, false, 0};
  before = state;
  assert(live_combat_apply_nonlethal_damage(&state, 38, &result) == LIVE_COMBAT_UNSUPPORTED);
  assert(same_state(state, before) && empty_result(result));

  state = (LiveCombatState){0, 0, 0, true, false, 0};
  before = state;
  assert(live_combat_apply_nonlethal_damage(&state, 1, &result) == LIVE_COMBAT_INVALID_STATE);
  assert(same_state(state, before) && empty_result(result));

  state = (LiveCombatState){20, -1, 0, true, false, 0};
  before = state;
  assert(live_combat_apply_nonlethal_damage(&state, 1, &result) == LIVE_COMBAT_INVALID_STATE);
  assert(same_state(state, before) && empty_result(result));

  state = (LiveCombatState){20, 0, INT64_MAX, true, false, 0};
  before = state;
  assert(live_combat_apply_nonlethal_damage(&state, 1, &result) == LIVE_COMBAT_OVERFLOW);
  assert(same_state(state, before) && empty_result(result));

  assert(live_combat_apply_nonlethal_damage(0, 1, &result) == LIVE_COMBAT_INVALID_STATE);
  assert(empty_result(result));
  assert(live_combat_apply_nonlethal_damage(&state, 1, 0) == LIVE_COMBAT_INVALID_STATE);
  return 0;
}

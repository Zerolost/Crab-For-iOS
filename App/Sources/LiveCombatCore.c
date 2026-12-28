#include "LiveCombatCore.h"
#include <limits.h>

LiveCombatStatus live_combat_apply_nonlethal_damage(LiveCombatState *state, int64_t resolved_damage, LiveCombatHitResult *result) {
  if (result) {
    *result = (LiveCombatHitResult){false, 0, 0, 0};
  }
  if (!state || !result) {
    return LIVE_COMBAT_INVALID_STATE;
  }
  if (state->over || !state->alive) {
    return LIVE_COMBAT_NO_OP;
  }
  if (state->hp < 0 || state->block < 0 || state->dealt < 0) {
    return LIVE_COMBAT_INVALID_STATE;
  }
  if (resolved_damage < 0) {
    return LIVE_COMBAT_NO_OP;
  }
  if (state->hp == 0) {
    return LIVE_COMBAT_INVALID_STATE;
  }
  if (state->unsupported_features != 0) {
    return LIVE_COMBAT_UNSUPPORTED;
  }
  int64_t amount = resolved_damage;
  int64_t blocked = state->block < amount ? state->block : amount;
  int64_t full = amount - blocked;
  if (full >= state->hp) {
    return LIVE_COMBAT_UNSUPPORTED;
  }
  if (state->dealt > INT64_MAX - full) {
    return LIVE_COMBAT_OVERFLOW;
  }
  state->block -= blocked;
  state->hp -= full;
  state->dealt += full;
  *result = (LiveCombatHitResult){true, full, blocked, full};
  return LIVE_COMBAT_APPLIED;
}

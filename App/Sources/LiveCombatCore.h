#ifndef LIVE_COMBAT_CORE_H
#define LIVE_COMBAT_CORE_H

#include <stdbool.h>
#include <stdint.h>

typedef enum {
  LIVE_COMBAT_APPLIED = 0,
  LIVE_COMBAT_NO_OP,
  LIVE_COMBAT_UNSUPPORTED,
  LIVE_COMBAT_INVALID_STATE,
  LIVE_COMBAT_OVERFLOW
} LiveCombatStatus;

enum {
  LIVE_COMBAT_FEATURE_NEGATIVE_CARD = 1u << 0,
  LIVE_COMBAT_FEATURE_OUTGOING_MODIFIERS = 1u << 1,
  LIVE_COMBAT_FEATURE_VULNERABILITY = 1u << 2,
  LIVE_COMBAT_FEATURE_DODGE = 1u << 3,
  LIVE_COMBAT_FEATURE_NONDEFAULT_OPTIONS = 1u << 4,
  LIVE_COMBAT_FEATURE_ULTRA = 1u << 5,
  LIVE_COMBAT_FEATURE_SHELL = 1u << 6,
  LIVE_COMBAT_FEATURE_THORNS = 1u << 7,
  LIVE_COMBAT_FEATURE_TARGET_HOOKS = 1u << 8
};

typedef struct {
  int64_t hp;
  int64_t block;
  int64_t dealt;
  bool alive;
  bool over;
  uint32_t unsupported_features;
} LiveCombatState;

typedef struct {
  bool emitted_hit;
  int64_t hp_lost;
  int64_t block_absorbed;
  int64_t full_damage;
} LiveCombatHitResult;

LiveCombatStatus live_combat_apply_nonlethal_damage(LiveCombatState *state, int64_t resolved_damage, LiveCombatHitResult *result);

#endif

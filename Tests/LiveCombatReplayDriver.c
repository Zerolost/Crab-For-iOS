#include "LiveCombatCore.h"
#include <errno.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static const char *status_name(LiveCombatStatus status) {
  switch (status) {
    case LIVE_COMBAT_APPLIED:
      return "APPLIED";
    case LIVE_COMBAT_NO_OP:
      return "NO_OP";
    case LIVE_COMBAT_UNSUPPORTED:
      return "UNSUPPORTED";
    case LIVE_COMBAT_INVALID_STATE:
      return "INVALID_STATE";
    case LIVE_COMBAT_OVERFLOW:
      return "OVERFLOW";
  }
  return "UNKNOWN";
}

static bool parse_int64(const char *text, int64_t *value) {
  char *end = NULL;
  intmax_t parsed;
  errno = 0;
  parsed = strtoimax(text, &end, 10);
  if (errno != 0 || end == text || *end != '\0') {
    return false;
  }
  *value = (int64_t)parsed;
  return true;
}

static bool parse_uint32(const char *text, uint32_t *value) {
  char *end = NULL;
  uintmax_t parsed;
  errno = 0;
  parsed = strtoumax(text, &end, 10);
  if (errno != 0 || end == text || *end != '\0' || parsed > UINT32_MAX) {
    return false;
  }
  *value = (uint32_t)parsed;
  return true;
}

static bool parse_bool(const char *text, bool *value) {
  int64_t parsed;
  if (!parse_int64(text, &parsed) || (parsed != 0 && parsed != 1)) {
    return false;
  }
  *value = parsed == 1;
  return true;
}

int main(int argc, char **argv) {
  int64_t hp;
  int64_t block;
  int64_t dealt;
  int64_t resolved_damage;
  bool alive;
  bool over;
  uint32_t unsupported_features;
  LiveCombatState state;
  LiveCombatHitResult result;
  LiveCombatStatus status;

  if (argc != 8 || !parse_int64(argv[1], &hp) || !parse_int64(argv[2], &block) || !parse_int64(argv[3], &dealt) || !parse_int64(argv[4], &resolved_damage) || !parse_bool(argv[5], &alive) || !parse_bool(argv[6], &over) || !parse_uint32(argv[7], &unsupported_features)) {
    fputs("usage: LiveCombatReplayDriver hp block dealt damage alive over unsupported_features\n", stderr);
    return 64;
  }

  state = (LiveCombatState){hp, block, dealt, alive, over, unsupported_features};
  result = (LiveCombatHitResult){false, 0, 0, 0};
  status = live_combat_apply_nonlethal_damage(&state, resolved_damage, &result);
  printf("{\"status\":\"%s\",\"hp\":%" PRId64 ",\"block\":%" PRId64 ",\"dealt\":%" PRId64 ",\"alive\":%s,\"over\":%s,\"unsupportedFeatures\":%" PRIu32 ",\"emittedHit\":%s,\"hpLost\":%" PRId64 ",\"blockAbsorbed\":%" PRId64 ",\"fullDamage\":%" PRId64 "}\n", status_name(status), state.hp, state.block, state.dealt, state.alive ? "true" : "false", state.over ? "true" : "false", state.unsupported_features, result.emitted_hit ? "true" : "false", result.hp_lost, result.block_absorbed, result.full_damage);
  return 0;
}

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include "Battle.h"
typedef enum {
  RattleTitle,
  RattleMode,
  RattleStory,
  RattleBattle,
  RattleReward,
  RattleGameOver,
  RattleVictory,
  RattleCodex,
  RattleAchievements,
  RattleSettings,
  RattleOnline
} RattleScreen;
typedef struct { uint8_t attack,block; } RattleMove;
typedef struct { const char *id; uint8_t cost,damage,block,heal,draw,crabIndex; } RattleCardSpec;
typedef struct { const char *id; uint8_t hp,crabIndex,moveCount; RattleMove moves[4]; } RattleEnemySpec;
typedef struct { const char *id; uint8_t lineCount,nextScene,enemy; } RattleSceneSpec;
typedef struct {
  Battle battle;
  uint8_t enemy,turn,handCount,drawCount,discardCount;
  uint8_t hand[5],draw[16],discard[16];
  uint16_t dealt,blocked;
} RattleFight;
typedef struct {
  uint8_t screen,difficulty,language,streamer,volume,fullscreen,hp,maxHp,scene,line,hasFight;
  uint16_t coins;
  uint32_t wins,seenCrabs,caughtCards,unlocked;
  uint64_t rngState;
  RattleFight fight;
  uint8_t reward[3],rewardCount;
} RattleGame;
#define RATTLE_SAVE_LEN 128
size_t rattle_card_count(void);
size_t rattle_scene_count(void);
size_t rattle_enemy_count(void);
size_t rattle_award_count(void);
const char *rattle_award_id(size_t index);
const RattleCardSpec *rattle_card(size_t index);
const RattleSceneSpec *rattle_scene(size_t index);
const RattleEnemySpec *rattle_enemy(size_t index);
void rattle_init(RattleGame *game);
void rattle_new_game(RattleGame *game,uint8_t difficulty);
void rattle_advance(RattleGame *game);
bool rattle_play(RattleGame *game,uint8_t handIndex);
void rattle_end_turn(RattleGame *game);
bool rattle_choose_reward(RattleGame *game,uint8_t index);
bool rattle_encode(const RattleGame *game,uint8_t output[RATTLE_SAVE_LEN]);
bool rattle_decode(RattleGame *game,const uint8_t input[RATTLE_SAVE_LEN]);

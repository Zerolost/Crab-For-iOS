#include <assert.h>
#include <stdint.h>
#include <string.h>
#include "RattleEngine.h"
int main(void) {
  assert(rattle_card_count()==16);
  assert(rattle_scene_count()==8);
  assert(rattle_enemy_count()==3);
  assert(rattle_award_count()==12);
  RattleGame game;
  rattle_init(&game);
  rattle_new_game(&game,0);
  assert(game.screen==RattleStory && game.hp==80 && game.scene==0);
  unsigned steps=0;
  while (game.screen!=RattleVictory && game.screen!=RattleGameOver && steps++<2000) {
    if (game.screen==RattleStory) rattle_advance(&game);
    else if (game.screen==RattleBattle) {
      int selected=-1;
      int score=-1;
      for (int i=0;i<game.fight.handCount;i++) {
        const RattleCardSpec *c=rattle_card(game.fight.hand[i]);
        if (c->cost>game.fight.battle.energy) continue;
        int value=c->damage*3+c->block*2+c->heal*2+c->draw*4-c->cost;
        if (value>score) { score=value; selected=i; }
      }
      if (selected<0) rattle_end_turn(&game);
      else rattle_play(&game,(uint8_t)selected);
    } else if (game.screen==RattleReward) assert(rattle_choose_reward(&game,0));
    else break;
  }
  assert(game.screen==RattleVictory);
  assert(game.wins==1 && game.coins==36);
  assert(game.seenCrabs && game.caughtCards && game.unlocked);
  game.language=2;game.streamer=1;game.volume=42;game.fullscreen=1;
  uint8_t bytes[RATTLE_SAVE_LEN];
  assert(rattle_encode(&game,bytes));
  RattleGame copy;
  assert(rattle_decode(&copy,bytes));
  uint8_t roundtrip[RATTLE_SAVE_LEN];
  assert(rattle_encode(&copy,roundtrip));
  assert(memcmp(bytes,roundtrip,sizeof(bytes))==0);
  bytes[20]^=1;
  assert(!rattle_decode(&copy,bytes));
}

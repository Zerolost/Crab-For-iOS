#include "RattleEngine.h"
#include <string.h>
#include "RattleContent.generated.h"
static const uint64_t seed=0x5EED1234ABCD0001ULL;
static uint64_t next(RattleGame *g) {
  uint64_t x=g->rngState;
  x^=x>>12;
  x^=x<<25;
  x^=x>>27;
  g->rngState=x;
  return x*0x2545F4914F6CDD1DULL;
}
static uint8_t subtract(uint8_t hp,uint8_t damage,uint8_t block) {
  uint8_t loss=damage>block?(uint8_t)(damage-block):0;
  return hp>loss?(uint8_t)(hp-loss):0;
}
static void shuffle(uint8_t *items,uint8_t count,RattleGame *g) {
  for (uint8_t n=count;n>1;n--) {
    uint8_t j=(uint8_t)(next(g)%n);
    uint8_t t=items[n-1];items[n-1]=items[j];items[j]=t;
  }
}
static int awardIndex(const char *id) {
  for (int i=0;i<RATTLE_AWARD_COUNT;i++) if (!strcmp(RATTLE_AWARDS[i],id)) return i;
  return -1;
}
static void unlock(RattleGame *g,const char *id) {
  int i=awardIndex(id);
  if (i>=0) g->unlocked|=1u<<(unsigned)i;
}
size_t rattle_card_count(void) { return RATTLE_CARD_COUNT; }
size_t rattle_scene_count(void) { return RATTLE_SCENE_COUNT; }
size_t rattle_enemy_count(void) { return RATTLE_ENEMY_COUNT; }
size_t rattle_award_count(void) { return RATTLE_AWARD_COUNT; }
const char *rattle_award_id(size_t i) { return i<RATTLE_AWARD_COUNT?RATTLE_AWARDS[i]:NULL; }
const RattleCardSpec *rattle_card(size_t i) { return i<RATTLE_CARD_COUNT?&RATTLE_CARDS[i]:NULL; }
const RattleSceneSpec *rattle_scene(size_t i) { return i<RATTLE_SCENE_COUNT?&RATTLE_SCENES[i]:NULL; }
const RattleEnemySpec *rattle_enemy(size_t i) { return i<RATTLE_ENEMY_COUNT?&RATTLE_ENEMIES[i]:NULL; }
void rattle_init(RattleGame *g) {
  if (!g) return;
  memset(g,0,sizeof(*g));
  g->screen=RattleTitle;
  g->hp=80;
  g->maxHp=80;
  g->difficulty=1;
  g->volume=80;
  g->rngState=seed;
}
void rattle_new_game(RattleGame *g,uint8_t difficulty) {
  if (!g) return;
  uint8_t language=g->language,streamer=g->streamer,volume=g->volume,fullscreen=g->fullscreen;
  rattle_init(g);
  g->language=language<3?language:0;
  g->streamer=streamer?1:0;
  g->volume=volume<=100?volume:80;
  g->fullscreen=fullscreen?1:0;
  g->screen=RattleStory;
  g->difficulty=difficulty?1:0;
}
static void beginTurn(RattleGame *g) {
  RattleFight *f=&g->fight;
  f->turn++;
  f->battle.energy=3;
  while (f->handCount<5) {
    if (!f->drawCount) {
      while (f->discardCount) f->draw[f->drawCount++]=f->discard[--f->discardCount];
      if (!f->drawCount) break;
      shuffle(f->draw,f->drawCount,g);
    }
    f->hand[f->handCount++]=f->draw[--f->drawCount];
  }
}
static void beginBattle(RattleGame *g,uint8_t enemy) {
  if (enemy>=RATTLE_ENEMY_COUNT) return;
  memset(&g->fight,0,sizeof(g->fight));
  g->hasFight=1;
  g->screen=RattleBattle;
  g->fight.enemy=enemy;
  g->fight.battle.hp=g->hp;
  g->fight.battle.enemy=RATTLE_ENEMIES[enemy].hp;
  g->fight.battle.energy=3;
  g->fight.battle.turn=1;
  for (uint8_t i=0;i<RATTLE_CARD_COUNT;i++) g->fight.draw[g->fight.drawCount++]=i;
  uint8_t crab=RATTLE_ENEMIES[enemy].crabIndex;
  if (crab<32) g->seenCrabs|=1u<<crab;
  beginTurn(g);
}
static void finishBattle(RattleGame *g,bool won) {
  RattleFight *f=&g->fight;
  g->hp=f->battle.hp;
  g->hasFight=0;
  if (!won) { g->screen=RattleGameOver;return; }
  const char *enemy=RATTLE_ENEMIES[f->enemy].id;
  if (!strcmp(enemy,"react")) unlock(g,"rewriteFront");
  if (!strcmp(enemy,"php")) unlock(g,"rewriteBack");
  if (!strcmp(enemy,"cplusplus")) unlock(g,"clear");
  if (f->dealt>=9) unlock(g,"zeroCost");
  if (f->blocked>=20) unlock(g,"borrowChecker");
  g->coins=(uint16_t)(g->coins+12);
  uint8_t pool[RATTLE_CARD_COUNT];
  for (uint8_t i=0;i<RATTLE_CARD_COUNT;i++) pool[i]=i;
  shuffle(pool,RATTLE_CARD_COUNT,g);
  g->rewardCount=3;
  memcpy(g->reward,pool,3);
  g->screen=RattleReward;
}
void rattle_advance(RattleGame *g) {
  if (!g || g->screen!=RattleStory || g->scene>=RATTLE_SCENE_COUNT) return;
  const RattleSceneSpec *s=&RATTLE_SCENES[g->scene];
  if ((uint16_t)g->line+1<s->lineCount) { g->line++;return; }
  if (s->enemy<RATTLE_ENEMY_COUNT) { beginBattle(g,s->enemy);return; }
  if (s->nextScene<RATTLE_SCENE_COUNT) { g->scene=s->nextScene;g->line=0;return; }
  g->wins++;
  unlock(g,"clear");
  g->screen=RattleVictory;
}
bool rattle_play(RattleGame *g,uint8_t handIndex) {
  if (!g || g->screen!=RattleBattle || !g->hasFight || handIndex>=g->fight.handCount) return false;
  RattleFight *f=&g->fight;
  uint8_t cardIndex=f->hand[handIndex];
  if (cardIndex>=RATTLE_CARD_COUNT) return false;
  const RattleCardSpec *c=&RATTLE_CARDS[cardIndex];
  if (c->cost>f->battle.energy) return false;
  if (c->damage) {
    f->battle.energy=(uint8_t)(f->battle.energy-c->cost);
    f->battle.enemy=subtract(f->battle.enemy,c->damage,f->battle.guard);
    f->battle.guard=f->battle.guard>c->damage?(uint8_t)(f->battle.guard-c->damage):0;
    f->dealt=(uint16_t)(f->dealt+c->damage);
  } else if (c->block) {
    f->battle.energy=(uint8_t)(f->battle.energy-c->cost);
    f->battle.shield=(uint8_t)(f->battle.shield+c->block>255?255:f->battle.shield+c->block);
    f->blocked=(uint16_t)(f->blocked+c->block);
  } else f->battle.energy=(uint8_t)(f->battle.energy-c->cost);
  if (c->heal) {
    uint16_t hp=(uint16_t)f->battle.hp+c->heal;
    f->battle.hp=(uint8_t)(hp>g->maxHp?g->maxHp:hp);
  }
  if (c->block && c->damage) {
    f->battle.shield=(uint8_t)(f->battle.shield+c->block>255?255:f->battle.shield+c->block);
    f->blocked=(uint16_t)(f->blocked+c->block);
  }
  memmove(&f->hand[handIndex],&f->hand[handIndex+1],f->handCount-handIndex-1);
  f->handCount--;
  f->discard[f->discardCount++]=cardIndex;
  if (c->draw && f->drawCount) f->hand[f->handCount++]=f->draw[--f->drawCount];
  if (!f->battle.enemy) finishBattle(g,true);
  return true;
}
void rattle_end_turn(RattleGame *g) {
  if (!g || g->screen!=RattleBattle || !g->hasFight || g->fight.enemy>=RATTLE_ENEMY_COUNT) return;
  RattleFight *f=&g->fight;
  const RattleEnemySpec *e=&RATTLE_ENEMIES[f->enemy];
  if (!e->moveCount) return;
  uint8_t damage=e->moves[f->turn%e->moveCount].attack;
  if (!g->difficulty) damage=(uint8_t)((uint16_t)damage*7/10);
  f->blocked=(uint16_t)(f->blocked+f->battle.shield);
  f->battle.hp=subtract(f->battle.hp,damage,f->battle.shield);
  f->battle.shield=0;
  f->battle.energy=3;
  f->battle.turn++;
  while (f->handCount) f->discard[f->discardCount++]=f->hand[--f->handCount];
  if (!f->battle.hp) { finishBattle(g,false);return; }
  if (!f->battle.enemy) { finishBattle(g,true);return; }
  beginTurn(g);
}
bool rattle_choose_reward(RattleGame *g,uint8_t index) {
  if (!g || g->screen!=RattleReward || index>=g->rewardCount) return false;
  uint8_t card=g->reward[index];
  if (card>=RATTLE_CARD_COUNT) return false;
  uint8_t crab=RATTLE_CARDS[card].crabIndex;
  if (crab<32) g->caughtCards|=1u<<crab;
  g->rewardCount=0;
  const RattleSceneSpec *s=&RATTLE_SCENES[g->scene];
  if (s->nextScene<RATTLE_SCENE_COUNT) { g->scene=s->nextScene;g->line=0;g->screen=RattleStory; }
  else { g->screen=RattleVictory;g->wins++;unlock(g,"clear"); }
  return true;
}
static void write16(uint8_t *b,size_t *p,uint16_t x) { b[(*p)++]=(uint8_t)x;b[(*p)++]=(uint8_t)(x>>8); }
static void write32(uint8_t *b,size_t *p,uint32_t x) { for (int i=0;i<4;i++) b[(*p)++]=(uint8_t)(x>>(i*8)); }
static void write64(uint8_t *b,size_t *p,uint64_t x) { for (int i=0;i<8;i++) b[(*p)++]=(uint8_t)(x>>(i*8)); }
static uint16_t read16(const uint8_t *b,size_t *p) { uint16_t x=b[*p];x|=(uint16_t)b[*p+1]<<8;*p+=2;return x; }
static uint32_t read32(const uint8_t *b,size_t *p) { uint32_t x=0;for(int i=0;i<4;i++)x|=(uint32_t)b[(*p)++]<<(i*8);return x; }
static uint64_t read64(const uint8_t *b,size_t *p) { uint64_t x=0;for(int i=0;i<8;i++)x|=(uint64_t)b[(*p)++]<<(i*8);return x; }
static uint32_t checksum(const uint8_t *b) { uint32_t h=2166136261u;for(size_t i=0;i<124;i++)h=(h^b[i])*16777619u;return h; }
static bool valid(const RattleGame *g) {
  if (g->screen>RattleOnline || g->difficulty>1 || g->language>2 || g->streamer>1 || g->volume>100 || g->fullscreen>1 || g->hp>g->maxHp || !g->maxHp || g->scene>=RATTLE_SCENE_COUNT || g->line>=RATTLE_SCENES[g->scene].lineCount || g->hasFight>1 || g->rewardCount>3) return false;
  if ((g->screen==RattleBattle)!=!!g->hasFight) return false;
  for (int i=0;i<g->rewardCount;i++) if (g->reward[i]>=RATTLE_CARD_COUNT) return false;
  if (g->hasFight) {
    const RattleFight *f=&g->fight;
    if (f->enemy>=RATTLE_ENEMY_COUNT || f->handCount>5 || f->drawCount>16 || f->discardCount>16 || f->battle.energy>3 || f->battle.hp>g->maxHp) return false;
    for (int i=0;i<f->handCount;i++) if (f->hand[i]>=RATTLE_CARD_COUNT) return false;
    for (int i=0;i<f->drawCount;i++) if (f->draw[i]>=RATTLE_CARD_COUNT) return false;
    for (int i=0;i<f->discardCount;i++) if (f->discard[i]>=RATTLE_CARD_COUNT) return false;
  }
  return true;
}
bool rattle_encode(const RattleGame *g,uint8_t out[RATTLE_SAVE_LEN]) {
  if (!g || !out || !valid(g)) return false;
  memset(out,0,RATTLE_SAVE_LEN);size_t p=0;
  out[p++]='C';out[p++]='R';out[p++]='N';out[p++]='G';out[p++]=3;
  out[p++]=g->screen;out[p++]=g->difficulty;out[p++]=g->language;out[p++]=g->streamer;out[p++]=g->volume;out[p++]=g->fullscreen;out[p++]=g->hp;out[p++]=g->maxHp;out[p++]=g->scene;out[p++]=g->line;out[p++]=g->hasFight;
  write16(out,&p,g->coins);write32(out,&p,g->wins);write64(out,&p,g->rngState);
  const RattleFight *f=&g->fight;
  out[p++]=f->enemy;out[p++]=f->turn;out[p++]=f->handCount;out[p++]=f->drawCount;out[p++]=f->discardCount;
  out[p++]=f->battle.hp;out[p++]=f->battle.enemy;out[p++]=f->battle.shield;out[p++]=f->battle.guard;out[p++]=f->battle.energy;write16(out,&p,f->battle.turn);
  memcpy(out+p,f->hand,5);p+=5;memcpy(out+p,f->draw,16);p+=16;memcpy(out+p,f->discard,16);p+=16;
  write16(out,&p,f->dealt);write16(out,&p,f->blocked);
  out[p++]=g->rewardCount;memcpy(out+p,g->reward,3);p+=3;write32(out,&p,g->seenCrabs);write32(out,&p,g->caughtCards);write32(out,&p,g->unlocked);
  if (p>124) return false;
  uint32_t sum=checksum(out);out[124]=(uint8_t)sum;out[125]=(uint8_t)(sum>>8);out[126]=(uint8_t)(sum>>16);out[127]=(uint8_t)(sum>>24);return true;
}
bool rattle_decode(RattleGame *g,const uint8_t in[RATTLE_SAVE_LEN]) {
  if (!g || !in || in[0]!='C' || in[1]!='R' || in[2]!='N' || in[3]!='G' || in[4]!=3) return false;
  uint32_t sum=checksum(in),saved=(uint32_t)in[124]|(uint32_t)in[125]<<8|(uint32_t)in[126]<<16|(uint32_t)in[127]<<24;
  if (sum!=saved) return false;
  RattleGame t;memset(&t,0,sizeof(t));size_t p=5;
  t.screen=in[p++];t.difficulty=in[p++];t.language=in[p++];t.streamer=in[p++];t.volume=in[p++];t.fullscreen=in[p++];t.hp=in[p++];t.maxHp=in[p++];t.scene=in[p++];t.line=in[p++];t.hasFight=in[p++];
  t.coins=read16(in,&p);t.wins=read32(in,&p);t.rngState=read64(in,&p);
  RattleFight *f=&t.fight;f->enemy=in[p++];f->turn=in[p++];f->handCount=in[p++];f->drawCount=in[p++];f->discardCount=in[p++];
  f->battle.hp=in[p++];f->battle.enemy=in[p++];f->battle.shield=in[p++];f->battle.guard=in[p++];f->battle.energy=in[p++];f->battle.turn=read16(in,&p);
  memcpy(f->hand,in+p,5);p+=5;memcpy(f->draw,in+p,16);p+=16;memcpy(f->discard,in+p,16);p+=16;
  f->dealt=read16(in,&p);f->blocked=read16(in,&p);t.rewardCount=in[p++];memcpy(t.reward,in+p,3);p+=3;t.seenCrabs=read32(in,&p);t.caughtCards=read32(in,&p);t.unlocked=read32(in,&p);
  if (p>124 || !valid(&t)) return false;
  *g=t;return true;
}

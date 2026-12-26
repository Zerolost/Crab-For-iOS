#include <stdint.h>
typedef struct { uint8_t hp,enemy,shield,guard,energy; uint16_t turn; } Battle;
static inline int hit(int hp,int damage,int shield) {
  int loss=damage>shield?damage-shield:0;
  return hp>loss?hp-loss:0;
}
static inline int play(Battle *b,int cost,int value,int defend) {
  if (!b->hp || !b->enemy || cost>b->energy) return 0;
  b->energy-=cost;
  if (defend) b->shield=b->shield+value>255?255:b->shield+value;
  else {
    b->enemy=hit(b->enemy,value,b->guard);
    b->guard=b->guard>value?b->guard-value:0;
  }
  return 1;
}
static inline void endTurn(Battle *b,int damage) {
  if (!b->hp || !b->enemy) return;
  b->hp=hit(b->hp,damage,b->shield);
  b->shield=0;
  b->energy=3;
  b->turn++;
}

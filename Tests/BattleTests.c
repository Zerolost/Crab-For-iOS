#include <assert.h>
#include "Battle.h"
int main(void) {
  Battle b={10,10,0,4,3,1};
  assert(play(&b,2,7,0) && b.enemy==7 && !b.guard);
  assert(!play(&b,2,9,0) && b.enemy==7 && b.energy==1);
  assert(play(&b,1,6,1));
  endTurn(&b,8);
  assert(b.hp==8 && !b.shield && b.energy==3 && b.turn==2);
  endTurn(&b,22);
  assert(!b.hp && !play(&b,1,6,0));
  for (int i=0;i<6;i++) {
    Battle p={36,32+10*i,0,0,3,1};
    while (p.enemy && p.hp && p.turn<10) {
      play(&p,2,14,0);
      play(&p,1,6,1);
      endTurn(&p,7+i+(p.turn%3==0?5:0));
    }
    assert(p.hp && !p.enemy);
  }
}

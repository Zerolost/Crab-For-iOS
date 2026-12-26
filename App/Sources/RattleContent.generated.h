#ifndef RATTLE_CONTENT_GENERATED_H
#define RATTLE_CONTENT_GENERATED_H
#define RATTLE_CARD_COUNT 16
#define RATTLE_SCENE_COUNT 8
#define RATTLE_ENEMY_COUNT 3
#define RATTLE_AWARD_COUNT 12
static const RattleCardSpec RATTLE_CARDS[RATTLE_CARD_COUNT] = {
{"hello",1,6,0,0,0,0},
{"unsafe",1,0,5,0,0,14},
{"borrow",2,4,4,0,0,0},
{"zero",2,9,0,0,0,16},
{"lifetime",2,0,8,0,0,15},
{"pattern",1,3,0,0,1,12},
{"iterator",1,4,0,0,0,5},
{"smartptr",3,0,11,0,0,13},
{"concurrent",3,12,0,0,0,12},
{"generic",2,5,5,0,0,11},
{"traitobj",2,0,7,0,1,9},
{"macro",1,8,0,0,0,10},
{"memory",2,0,0,6,0,0},
{"nogc",3,10,0,0,0,0},
{"compile",1,0,9,0,0,22},
{"rewrite",4,15,0,0,0,23},
};
static const RattleEnemySpec RATTLE_ENEMIES[RATTLE_ENEMY_COUNT] = {
{"react",40,1,4,{{6,0},{4,4},{8,0},{5,5}}},
{"php",55,8,4,{{7,0},{5,5},{9,0},{6,6}}},
{"cplusplus",70,255,4,{{8,0},{6,6},{10,0},{7,7}}},
};
static const RattleSceneSpec RATTLE_SCENES[RATTLE_SCENE_COUNT] = {
{"intro",9,1,255},
{"front",6,2,255},
{"front_boss",2,3,0},
{"back",5,4,255},
{"back_boss",2,5,1},
{"altar",7,6,255},
{"altar_boss",2,7,2},
{"ending",4,255,255},
};
static const char * const RATTLE_AWARDS[RATTLE_AWARD_COUNT] = {
"first",
"rewriteFront",
"rewriteBack",
"zeroCost",
"noGc",
"borrowChecker",
"memorySafe",
"crabFisher",
"codexHunter",
"streamer",
"clear",
"polyglot",
};
#endif

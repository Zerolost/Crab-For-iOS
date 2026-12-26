import json,sys
from pathlib import Path
data=json.loads(Path(sys.argv[1]).read_text())
out=Path(sys.argv[2])
ids={x['id']:i for i,x in enumerate(data['scenes'])}
enemies={x['id']:i for i,x in enumerate(data['enemies'])}
crabs={x['id']:i for i,x in enumerate(data['crabs'])}
lines=['#ifndef RATTLE_CONTENT_GENERATED_H','#define RATTLE_CONTENT_GENERATED_H',f'#define RATTLE_CARD_COUNT {len(data["cards"])}',f'#define RATTLE_SCENE_COUNT {len(data["scenes"])}',f'#define RATTLE_ENEMY_COUNT {len(data["enemies"])}',f'#define RATTLE_AWARD_COUNT {len(data["awards"])}']
lines.append('static const RattleCardSpec RATTLE_CARDS[RATTLE_CARD_COUNT] = {')
for x in data['cards']:
  crab=crabs[data['cardToCrab'][x['id']]]
  lines.append('{'+','.join([json.dumps(x['id']),str(x['cost']),str(x['damage']),str(x['block']),str(x['heal']),str(x['draw']),str(crab)])+'},')
lines.append('};')
lines.append('static const RattleEnemySpec RATTLE_ENEMIES[RATTLE_ENEMY_COUNT] = {')
for x in data['enemies']:
 moves=x['moves'];assert len(moves)<=4
 pairs=','.join('{'+str(m[0])+','+str(m[1])+'}' for m in moves)
 lines.append('{'+json.dumps(x['id'])+','+str(x['hp'])+','+str(crabs.get(x['id'],255))+','+str(len(moves))+',{'+pairs+'}},')
lines.append('};')
lines.append('static const RattleSceneSpec RATTLE_SCENES[RATTLE_SCENE_COUNT] = {')
for x in data['scenes']:
 nxt=ids.get(x['next'],255);enemy=enemies.get(x['enemy'],255)
 lines.append('{'+json.dumps(x['id'])+','+str(len(x['lines']))+','+str(nxt)+','+str(enemy)+'},')
lines.append('};')
lines.append('static const char * const RATTLE_AWARDS[RATTLE_AWARD_COUNT] = {')
for x in data['awards']:
  lines.append(json.dumps(x['id'])+',')
lines.append('};')
lines.append('#endif')
out.parent.mkdir(parents=True,exist_ok=True);out.write_text('\n'.join(lines)+'\n')
print(out.stat().st_size)

#import <Foundation/Foundation.h>
#import "OriginalCardRuntime.h"
static NSDictionary *card(NSDictionary *catalog,NSString *identifier) {
  NSDictionary *cards=catalog[@"cards"];
  for (NSDictionary *entry in cards.allValues) if ([entry[@"id"] isEqualToString:identifier]) return entry;
  return nil;
}
int main(void) {
  @autoreleasepool {
    NSString *path=NSProcessInfo.processInfo.environment[@"CRAB_CATALOG"];
    NSData *data=[NSData dataWithContentsOfFile:path];
    NSDictionary *catalog=[NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    NSDictionary *attack=card(catalog,@"asm");
    NSDictionary *run=card(catalog,@"cargo_run");
    NSDictionary *defend=card(catalog,@"borrowck");
    NSDictionary *hybrid=card(catalog,@"dk_bun");
    NSDictionary *unsupported=card(catalog,@"p_restore");
    NSDictionary *added=card(catalog,@"fork_star");
    if (!attack || !run || !defend || !hybrid || !unsupported || !added) return 1;
    OriginalCardRuntime *runtime=[[OriginalCardRuntime alloc] initWithPlayerHP:20 enemyHP:30 energy:3];
    OriginalCardRuntime *probe=[[OriginalCardRuntime alloc] initWithPlayerHP:20 enemyHP:30 energy:3];
    [probe.context evaluateScript:@"engine.hit(engine._enemies[0],7)"];
    if (probe.enemyHP!=23 || probe.lastError) return 11;
    [probe.context evaluateScript:@"engine._enemies[0].block=5;engine.hit(engine._enemies[0],7,{pure:true})"];
    if (probe.enemyHP!=16 || [probe.target[@"block"] toInt32]!=5 || probe.lastError) return 20;
    NSString *reason=nil;
    if (![runtime executePlayFunction:attack[@"play"] numbers:@{@"dmg":@7} reason:&reason]) return 2;
    if (runtime.enemyHP!=23) return 3;
    JSValue *draw=runtime.engine[@"draw_"];
    [draw invokeMethod:@"push" withArguments:@[@"existing"]];
    if (![runtime executePlayFunction:run[@"play"] numbers:@{@"dmg":@4,@"draw":@1} reason:&reason]) return 4;
    if (runtime.enemyHP!=19 || runtime.handCount!=1) return 5;
    if (![runtime executePlayFunction:defend[@"play"] numbers:@{@"block":@8} reason:&reason]) return 6;
    if (runtime.playerBlock!=8) return 7;
    if (![runtime executePlayFunction:hybrid[@"play"] numbers:@{@"heal":@5,@"block":@3} reason:&reason]) return 8;
    if (runtime.playerHP!=20 || runtime.playerBlock!=11) return 9;
    reason=nil;
    if ([runtime supportsPlayFunction:unsupported[@"play"] reason:&reason] || !reason.length) return 10;
    if (![runtime supportsPlayFunction:added[@"play"] reason:&reason]) return 12;
    OriginalCardRuntime *addRuntime=[[OriginalCardRuntime alloc] initWithPlayerHP:80 enemyHP:120 energy:3];
    if (![addRuntime executePlayFunction:added[@"play"] numbers:@{@"block":@4} reason:&reason]) return 17;
    if (addRuntime.playerBlock!=4 || ![addRuntime.handCardIDs containsObject:@"star_tok"]) return 18;
    NSArray<NSString *> *supported=@[@"asm",@"cargo_run",@"borrowck",@"dk_bun",@"coffee",@"clippy",@"op_cut",@"baozi",@"dk_unplug",@"op_focus",@"op_share",@"matching",@"contrib",@"p_suite",@"fc_audit",@"st_halving",@"fork_star",@"dk_crowbar",@"dk_candle",@"dk_reboot"];
    for (NSString *identifier in supported) {
      NSDictionary *entry=card(catalog,identifier);
      if (!entry || ![runtime supportsPlayFunction:entry[@"play"] reason:&reason]) return 19;
    }
    OriginalCardRuntime *battle=[[OriginalCardRuntime alloc] initWithPlayerHP:80 enemyHP:120 energy:3];
    [battle resetWithCardIDs:@[@"fork_star",@"borrowck",@"dk_bun",@"coffee",@"asm"]];
    if (battle.handCount!=5 || battle.energy!=3) return 13;
    if (![battle playCardSource:attack[@"play"] numbers:@{@"dmg":@38} cardID:@"asm" cost:2 reason:&reason]) return 14;
    if (battle.enemyHP!=82 || battle.handCount!=4 || battle.energy!=1 || battle.discardCount!=1) return 15;
    [battle endTurn];
    if (battle.handCount!=5 || battle.energy!=3 || battle.discardCount!=0) return 16;
    NSLog(@"JSC supported original effects and native card battle flow passed");
  }
  return 0;
}

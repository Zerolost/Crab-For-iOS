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
    NSDictionary *online=card(catalog,@"p_restore");
    if (!attack || !run || !defend || !hybrid || !online) return 1;
    OriginalCardRuntime *runtime=[[OriginalCardRuntime alloc] initWithPlayerHP:20 enemyHP:30 energy:3];
    OriginalCardRuntime *probe=[[OriginalCardRuntime alloc] initWithPlayerHP:20 enemyHP:30 energy:3];
    JSValue *probeResult=[probe.context evaluateScript:@"engine.hit(engine._enemies[0],7,null)"];
    NSLog(@"direct hit result %@ hp %ld error %@",probeResult.toString,(long)probe.enemyHP,probe.lastError);
    NSString *reason=nil;
    if (![runtime executePlayFunction:attack[@"play"] numbers:@{@"dmg":@7} reason:&reason]) { NSLog(@"asm rejected: %@ source=%@",reason,attack[@"play"]);return 2; }
    if (runtime.enemyHP!=23) return 3;
    JSValue *draw=runtime.engine[@"draw_"];
    [draw invokeMethod:@"push" withArguments:@[@"existing"]];
    if (![runtime executePlayFunction:run[@"play"] numbers:@{@"dmg":@4,@"draw":@1} reason:&reason]) return 4;
    if (runtime.enemyHP!=19 || runtime.handCount!=1) return 5;
    if (![runtime executePlayFunction:defend[@"play"] numbers:@{@"block":@8} reason:&reason]) return 6;
    if (runtime.playerBlock!=8) return 7;
    if (![runtime executePlayFunction:hybrid[@"play"] numbers:@{@"heal":@5,@"block":@3} reason:&reason]) return 8;
    if (runtime.playerHP!=20 || runtime.playerBlock!=11) return 9;
    if ([runtime supportsPlayFunction:online[@"play"] reason:&reason]) return 10;
    NSLog(@"JSC original card effect subset and multiplayer rejection passed");
  }
  return 0;
}

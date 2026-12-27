#import "OriginalCardRuntime.h"
@class OriginalCardRuntime;
@protocol OriginalCardBridgeExport <JSExport>
JSExportAs(hit, - (void)hit:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options);
JSExportAs(hitAll, - (void)hitAll:(JSValue *)amount options:(JSValue *)options);
JSExportAs(gainBlock, - (void)gainBlock:(JSValue *)first second:(JSValue *)second);
JSExportAs(heal, - (void)heal:(JSValue *)first second:(JSValue *)second);
- (void)gainEnergy:(JSValue *)amount;
- (void)draw:(JSValue *)amount;
JSExportAs(status, - (void)status:(JSValue *)destination key:(JSValue *)key value:(JSValue *)value);
JSExportAs(setStatus, - (void)setStatus:(JSValue *)destination key:(JSValue *)key value:(JSValue *)value);
JSExportAs(power, - (void)power:(JSValue *)key value:(JSValue *)value);
JSExportAs(riir, - (void)riir:(JSValue *)destination value:(JSValue *)value);
- (void)strip:(JSValue *)destination;
- (void)emit:(JSValue *)name;
- (JSValue *)alive;
- (JSValue *)randomEnemy;
JSExportAs(add, - (void)add:(JSValue *)identifier pile:(JSValue *)pile amount:(JSValue *)amount options:(JSValue *)options);
- (void)craft:(JSValue *)amount;
- (void)cloneCard:(JSValue *)card;
JSExportAs(toss, - (void)toss:(JSValue *)card destination:(JSValue *)destination);
- (void)transmute:(JSValue *)card rare:(JSValue *)rare;
- (void)collect:(JSValue *)amount;
- (void)upstream:(JSValue *)copies;
- (void)retractAll;
- (void)reorg:(JSValue *)maximum;
- (void)takeLiq:(JSValue *)destination amount:(JSValue *)amount;
- (void)restart;
- (void)echo:(JSValue *)card;
JSExportAs(ship, - (void)ship:(JSValue *)destination amount:(JSValue *)amount);
JSExportAs(damage, - (void)damage:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options);
- (void)loseHp:(JSValue *)amount source:(JSValue *)source;
- (void)clearPride:(JSValue *)destination;
- (void)detonate:(JSValue *)destination multiplier:(JSValue *)multiplier;
- (void)charge:(JSValue *)amount;
- (void)hush:(JSValue *)destination amount:(JSValue *)amount;
- (void)inject:(JSValue *)destination amount:(JSValue *)amount;
- (void)roleplay:(JSValue *)destination;
- (void)cancelIntent:(JSValue *)destination;
- (void)crackShell:(JSValue *)destination;
- (void)todo:(JSValue *)destination;
JSExportAs(ally, - (void)ally:(JSValue *)name action:(JSValue *)action target:(JSValue *)target);
- (JSValue *)check:(JSValue *)value;
- (void)say:(JSValue *)speaker text:(JSValue *)text;
- (void)as:(JSValue *)unit callback:(JSValue *)callback;
- (void)team:(JSValue *)callback;
- (JSValue *)mate;
- (JSValue *)weakest;
- (JSValue *)fallen;
- (void)raise:(JSValue *)unit amount:(JSValue *)amount;
- (JSValue *)anyAttack;
@end
@interface OriginalCardBridge:NSObject<OriginalCardBridgeExport>
- (instancetype)initWithRuntime:(OriginalCardRuntime *)runtime;
@end

@interface OriginalCardRuntime ()
@property(nonatomic,readwrite) JSContext *context;
@property(nonatomic,readwrite) JSValue *engine;
@property(nonatomic,readwrite) JSValue *player;
@property(nonatomic,readwrite) JSValue *target;
@property(nonatomic,readwrite) NSString *lastError;
@property(nonatomic,strong) JSValue *hand;
@property(nonatomic,strong) JSValue *drawPile;
@property(nonatomic,strong) JSValue *discardPile;
@property(nonatomic,strong) NSMutableArray<NSString *> *events;
@property(nonatomic) uint64_t rngState;
- (JSValue *)unit:(JSValue *)value;
- (void)hit:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options;
- (void)hitAll:(JSValue *)amount options:(JSValue *)options;
- (void)gainBlock:(JSValue *)first second:(JSValue *)second;
- (void)heal:(JSValue *)first second:(JSValue *)second;
- (void)gainEnergy:(JSValue *)amount;
- (void)draw:(JSValue *)amount;
- (void)status:(JSValue *)destination key:(JSValue *)key value:(JSValue *)value absolute:(BOOL)absolute;
- (void)event:(NSString *)value;
- (uint64_t)nextRandom;
- (void)add:(JSValue *)identifier pile:(JSValue *)pile amount:(JSValue *)amount options:(JSValue *)options;
- (void)craft:(JSValue *)amount;
- (void)cloneCard:(JSValue *)card;
- (void)toss:(JSValue *)card destination:(JSValue *)destination;
- (void)transmute:(JSValue *)card rare:(JSValue *)rare;
- (void)collect:(JSValue *)amount;
- (void)upstream:(JSValue *)copies;
- (void)retractAll;
- (void)reorg:(JSValue *)maximum;
- (void)takeLiq:(JSValue *)destination amount:(JSValue *)amount;
- (void)restart;
- (void)echo:(JSValue *)card;
- (void)ship:(JSValue *)destination amount:(JSValue *)amount;
- (void)damage:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options;
- (void)loseHp:(JSValue *)amount source:(JSValue *)source;
- (void)clearPride:(JSValue *)destination;
- (void)detonate:(JSValue *)destination multiplier:(JSValue *)multiplier;
- (void)charge:(JSValue *)amount;
- (void)hush:(JSValue *)destination amount:(JSValue *)amount;
- (void)inject:(JSValue *)destination amount:(JSValue *)amount;
- (void)roleplay:(JSValue *)destination;
- (void)cancelIntent:(JSValue *)destination;
- (void)crackShell:(JSValue *)destination;
- (void)todo:(JSValue *)destination;
- (void)ally:(JSValue *)name action:(JSValue *)action target:(JSValue *)target;
- (JSValue *)check:(JSValue *)value;
- (void)say:(JSValue *)speaker text:(JSValue *)text;
- (void)as:(JSValue *)unit callback:(JSValue *)callback;
- (void)team:(JSValue *)callback;
- (JSValue *)mate;
- (JSValue *)weakest;
- (JSValue *)fallen;
- (void)raise:(JSValue *)unit amount:(JSValue *)amount;
@property(nonatomic,strong) OriginalCardBridge *bridge;
@end
@interface OriginalCardBridge ()
@property(nonatomic,weak) OriginalCardRuntime *runtime;
@end
@implementation OriginalCardBridge
- (instancetype)initWithRuntime:(OriginalCardRuntime *)runtime {
  self=[super init];
  if (self) _runtime=runtime;
  return self;
}
- (void)hit:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options { [_runtime hit:destination amount:amount options:options]; }
- (void)hitAll:(JSValue *)amount options:(JSValue *)options { [_runtime hitAll:amount options:options]; }
- (void)gainBlock:(JSValue *)first second:(JSValue *)second { [_runtime gainBlock:first second:second]; }
- (void)heal:(JSValue *)first second:(JSValue *)second { [_runtime heal:first second:second]; }
- (void)gainEnergy:(JSValue *)amount { [_runtime gainEnergy:amount]; }
- (void)draw:(JSValue *)amount { [_runtime draw:amount]; }
- (void)status:(JSValue *)destination key:(JSValue *)key value:(JSValue *)value { [_runtime status:destination key:key value:value absolute:NO]; }
- (void)setStatus:(JSValue *)destination key:(JSValue *)key value:(JSValue *)value { [_runtime status:destination key:key value:value absolute:YES]; }
- (void)power:(JSValue *)key value:(JSValue *)value { [_runtime status:_runtime.player key:key value:value absolute:NO]; }
- (void)riir:(JSValue *)destination value:(JSValue *)value { [_runtime status:destination key:[JSValue valueWithObject:@"riir" inContext:_runtime.context] value:value absolute:NO]; }
- (void)strip:(JSValue *)destination { JSValue *unit=[_runtime unit:destination];unit[@"block"]=@0;[_runtime event:@"strip"]; }
- (void)emit:(JSValue *)name { [_runtime event:name.toString ?: @""]; }
- (JSValue *)alive { return [_runtime.context evaluateScript:@"engine._enemies.filter(x=>x.alive)"]; }
- (JSValue *)randomEnemy { return _runtime.target; }
- (JSValue *)anyAttack { return _runtime.target; }
- (void)raise:(JSValue *)unit amount:(JSValue *)amount { [_runtime raise:unit amount:amount]; }
- (void)add:(JSValue *)identifier pile:(JSValue *)pile amount:(JSValue *)amount options:(JSValue *)options { [_runtime add:identifier pile:pile amount:amount options:options]; }
- (void)craft:(JSValue *)amount { [_runtime craft:amount]; }
- (void)cloneCard:(JSValue *)card { [_runtime cloneCard:card]; }
- (void)toss:(JSValue *)card destination:(JSValue *)destination { [_runtime toss:card destination:destination]; }
- (void)transmute:(JSValue *)card rare:(JSValue *)rare { [_runtime transmute:card rare:rare]; }
- (void)collect:(JSValue *)amount { [_runtime collect:amount]; }
- (void)upstream:(JSValue *)copies { [_runtime upstream:copies]; }
- (void)retractAll { [_runtime retractAll]; }
- (void)reorg:(JSValue *)maximum { [_runtime reorg:maximum]; }
- (void)takeLiq:(JSValue *)destination amount:(JSValue *)amount { [_runtime takeLiq:destination amount:amount]; }
- (void)restart { [_runtime restart]; }
- (void)echo:(JSValue *)card { [_runtime echo:card]; }
- (void)ship:(JSValue *)destination amount:(JSValue *)amount { [_runtime ship:destination amount:amount]; }
- (void)damage:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options { [_runtime damage:destination amount:amount options:options]; }
- (void)loseHp:(JSValue *)amount source:(JSValue *)source { [_runtime loseHp:amount source:source]; }
- (void)clearPride:(JSValue *)destination { [_runtime clearPride:destination]; }
- (void)detonate:(JSValue *)destination multiplier:(JSValue *)multiplier { [_runtime detonate:destination multiplier:multiplier]; }
- (void)charge:(JSValue *)amount { [_runtime charge:amount]; }
- (void)hush:(JSValue *)destination amount:(JSValue *)amount { [_runtime hush:destination amount:amount]; }
- (void)inject:(JSValue *)destination amount:(JSValue *)amount { [_runtime inject:destination amount:amount]; }
- (void)roleplay:(JSValue *)destination { [_runtime roleplay:destination]; }
- (void)cancelIntent:(JSValue *)destination { [_runtime cancelIntent:destination]; }
- (void)crackShell:(JSValue *)destination { [_runtime crackShell:destination]; }
- (void)todo:(JSValue *)destination { [_runtime todo:destination]; }
- (void)ally:(JSValue *)name action:(JSValue *)action target:(JSValue *)target { [_runtime ally:name action:action target:target]; }
- (JSValue *)check:(JSValue *)value { return [_runtime check:value]; }
- (void)say:(JSValue *)speaker text:(JSValue *)text { [_runtime say:speaker text:text]; }
- (void)as:(JSValue *)unit callback:(JSValue *)callback { [_runtime as:unit callback:callback]; }
- (void)team:(JSValue *)callback { [_runtime team:callback]; }
- (JSValue *)mate { return [_runtime mate]; }
- (JSValue *)weakest { return [_runtime weakest]; }
- (JSValue *)fallen { return [_runtime fallen]; }
@end
@implementation OriginalCardRuntime
- (instancetype)initWithPlayerHP:(NSInteger)playerHP enemyHP:(NSInteger)enemyHP energy:(NSInteger)energy {
  self=[super init];
  if (!self) return nil;
  _events=[NSMutableArray array];
  _rngState=UINT64_C(0x9E3779B97F4A7C15);
  _context=[JSContext new];
  __weak OriginalCardRuntime *weakSelf=self;
  _context.exceptionHandler=^(JSContext *context,JSValue *exception){ (void)context;weakSelf.lastError=exception.toString ?: @"JavaScript effect failed"; };
  JSValue *(^object)(void)=^JSValue *{ return [JSValue valueWithNewObjectInContext:weakSelf.context]; };
  _bridge=[[OriginalCardBridge alloc] initWithRuntime:self];
  _engine=[JSValue valueWithObject:_bridge inContext:_context];
  _player=object();
  _target=object();
  _player[@"hp"]=@(MAX(playerHP,1));
  _player[@"maxHp"]=@(MAX(playerHP,1));
  _player[@"block"]=@0;
  _player[@"energy"]=@(MAX(energy,0));
  _player[@"st"]=object();
  _target[@"hp"]=@(MAX(enemyHP,1));
  _target[@"maxHp"]=@(MAX(enemyHP,1));
  _target[@"block"]=@0;
  _target[@"alive"]=@YES;
  _target[@"st"]=object();
  _engine[@"player"]=_player;
  _engine[@"over"]=[JSValue valueWithBool:NO inContext:_context];
  _hand=[JSValue valueWithNewArrayInContext:_context];
  _drawPile=[JSValue valueWithNewArrayInContext:_context];
  _discardPile=[JSValue valueWithNewArrayInContext:_context];
  _engine[@"hand"]=_hand;
  _engine[@"draw_"]=_drawPile;
  _engine[@"discard"]=_discardPile;
  _engine[@"exhaust"]=[JSValue valueWithNewArrayInContext:_context];
  _engine[@"flags"]=object();
  _engine[@"tabs"]=@0;
  JSValue *enemyArray=[JSValue valueWithNewArrayInContext:_context];
  [enemyArray setObject:_target atIndexedSubscript:0];
  _engine[@"_enemies"]=enemyArray;
  _context[@"engine"]=_engine;
  return self;
}
- (JSValue *)unit:(JSValue *)value {
  if (!value || value.isUndefined || value.isNull) return self.target;
  if (value.isString && [value.toString isEqualToString:@"player"]) return self.player;
  return value;
}
- (NSInteger)integer:(JSValue *)value fallback:(NSInteger)fallback {
  return !value || value.isUndefined || value.isNull?fallback:value.toInt32;
}
- (uint64_t)nextRandom {
  uint64_t value=self.rngState;
  value^=value>>12;
  value^=value<<25;
  value^=value>>27;
  self.rngState=value;
  return value*UINT64_C(0x2545F4914F6CDD1D);
}
- (void)event:(NSString *)value {
  [self.events addObject:value];
  if (self.events.count>64) [self.events removeObjectAtIndex:0];
}
- (void)hit:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options {
  if (destination.isNumber) { options=amount;amount=destination;destination=self.target; }
  JSValue *unit=[self unit:destination];
  if (!unit[@"alive"].isUndefined && ![unit[@"alive"] toBool]) return;
  NSInteger damage=MAX(0,[self integer:amount fallback:0]);
  NSInteger repetitions=1;
  BOOL pure=options && !options.isUndefined && !options.isNull && [options[@"pure"] toBool];
  if (options && !options.isUndefined && !options.isNull) repetitions=MAX(1,[self integer:options[@"times"] fallback:1]);
  for (NSInteger i=0;i<repetitions;i++) {
    NSInteger shield=pure?0:MAX(0,[self integer:unit[@"block"] fallback:0]);
    NSInteger loss=MAX(0,damage-shield);
    if (!pure) unit[@"block"]=@(MAX(0,shield-damage));
    unit[@"hp"]=@(MAX(0,[self integer:unit[@"hp"] fallback:0]-loss));
    unit[@"alive"]=@([self integer:unit[@"hp"] fallback:0]>0);
  }
  [self event:@"hit"];
}
- (void)hitAll:(JSValue *)amount options:(JSValue *)options {
  JSValue *enemies=self.engine[@"_enemies"];
  for (NSUInteger i=0;i<enemies.toArray.count;i++) {
    JSValue *unit=enemies[i];
    if ([unit[@"alive"] toBool]) [self hit:unit amount:amount options:options];
  }
}
- (void)gainBlock:(JSValue *)first second:(JSValue *)second {
  JSValue *unit=first.isNumber?self.player:[self unit:first];
  NSInteger amount=first.isNumber?[self integer:first fallback:0]:[self integer:second fallback:0];
  unit[@"block"]=@(MIN(255,[self integer:unit[@"block"] fallback:0]+MAX(0,amount)));
  [self event:@"block"];
}
- (void)heal:(JSValue *)first second:(JSValue *)second {
  JSValue *unit=first.isNumber?self.player:[self unit:first];
  NSInteger amount=first.isNumber?[self integer:first fallback:0]:[self integer:second fallback:0];
  unit[@"hp"]=@(MIN([self integer:unit[@"maxHp"] fallback:255],[self integer:unit[@"hp"] fallback:0]+MAX(0,amount)));
  [self event:@"heal"];
}
- (void)gainEnergy:(JSValue *)amount {
  self.player[@"energy"]=@([self integer:self.player[@"energy"] fallback:0]+MAX(0,[self integer:amount fallback:0]));
  [self event:@"energy"];
}
- (void)draw:(JSValue *)amount {
  NSInteger count=MAX(0,[self integer:amount fallback:0]);
  for (NSInteger drawn=0;drawn<count && self.hand.toArray.count<10;drawn++) {
    if (!self.drawPile.toArray.count) {
      NSArray *discarded=self.discardPile.toArray;
      if (!discarded.count) break;
      for (id card in discarded) [self.drawPile invokeMethod:@"push" withArguments:@[card]];
      [self.discardPile invokeMethod:@"splice" withArguments:@[@0,@(discarded.count)]];
      for (NSUInteger end=discarded.count;end>1;end--) {
        NSUInteger index=(NSUInteger)([self nextRandom]%end);
        JSValue *left=self.drawPile[end-1];
        JSValue *right=self.drawPile[index];
        [self.drawPile setObject:right atIndexedSubscript:end-1];
        [self.drawPile setObject:left atIndexedSubscript:index];
      }
    }
    if (!self.drawPile.toArray.count) break;
    id card=self.drawPile[0];
    [self.drawPile invokeMethod:@"splice" withArguments:@[@0,@1]];
    [self.hand invokeMethod:@"push" withArguments:@[card]];
  }
  [self event:@"draw"];
}
- (void)status:(JSValue *)destination key:(JSValue *)key value:(JSValue *)value absolute:(BOOL)absolute {
  JSValue *unit=[self unit:destination];
  NSString *name=key.toString ?: @"";
  NSInteger old=[self integer:unit[@"st"][name] fallback:0];
  NSInteger next=absolute?[self integer:value fallback:0]:old+[self integer:value fallback:0];
  if (next) unit[@"st"][name]=@(next);
  else [unit[@"st"] deleteProperty:name];
  [self event:name];
}
- (void)add:(JSValue *)identifier pile:(JSValue *)pile amount:(JSValue *)amount options:(JSValue *)options {
  NSString *cardID=identifier.toString ?: @"";
  NSString *pileName=pile.toString ?: @"hand";
  JSValue *array=[pileName isEqualToString:@"draw"]?self.drawPile:[pileName isEqualToString:@"discard"]?self.discardPile:self.hand;
  NSInteger count=MAX(0,[self integer:amount fallback:1]);
  for (NSInteger i=0;i<count;i++) {
    JSValue *card=[JSValue valueWithNewObjectInContext:self.context];
    card[@"id"]=cardID;
    card[@"temp"]=options && !options.isUndefined && !options.isNull?@([self integer:options[@"temp"] fallback:0]>0):@NO;
    [array invokeMethod:@"push" withArguments:@[card]];
  }
  [self event:@"add"];
}
- (void)craft:(JSValue *)amount { [self event:@"craft"]; }
- (void)cloneCard:(JSValue *)card {
  if (!card || card.isUndefined || card.isNull) return;
  JSValue *copy=[JSValue valueWithNewObjectInContext:self.context];
  copy[@"id"]=card[@"id"] ?: @"";
  [self.hand invokeMethod:@"push" withArguments:@[copy]];
  [self event:@"cloneCard"];
}
- (void)toss:(JSValue *)card destination:(JSValue *)destination {
  if (!card || card.isUndefined || card.isNull) return;
  JSValue *index=[self.hand invokeMethod:@"indexOf" withArguments:@[card]];
  if (index.toInt32<0) return;
  [self.hand invokeMethod:@"splice" withArguments:@[@(index.toInt32),@1]];
  JSValue *array=[destination.toString isEqualToString:@"exhaust"]?self.engine[@"exhaust"]:self.discardPile;
  [array invokeMethod:@"push" withArguments:@[card]];
  [self event:@"toss"];
}
- (void)transmute:(JSValue *)card rare:(JSValue *)rare { [self event:@"transmute"]; }
- (void)collect:(JSValue *)amount { [self gainEnergy:amount]; }
- (void)upstream:(JSValue *)copies { [self event:@"upstream"]; }
- (void)retractAll { [self event:@"retractAll"]; }
- (void)reorg:(JSValue *)maximum { [self event:@"reorg"]; }
- (void)takeLiq:(JSValue *)destination amount:(JSValue *)amount { [self status:destination key:[JSValue valueWithObject:@"liq" inContext:self.context] value:amount absolute:NO]; }
- (void)restart { self.engine[@"over"]=[JSValue valueWithBool:NO inContext:self.context];[self event:@"restart"]; }
- (void)echo:(JSValue *)card { [self cloneCard:card]; }
- (void)ship:(JSValue *)destination amount:(JSValue *)amount { [self hit:destination amount:amount options:nil]; }
- (void)damage:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options {
  JSValue *unit=[self unit:destination];
  NSInteger hp=[self integer:unit[@"hp"] fallback:0]-MAX(0,[self integer:amount fallback:0]);
  unit[@"hp"]=@(MAX(0,hp));unit[@"alive"]=@(hp>0);[self event:@"damage"];
  if (unit==self.player && hp<=0) self.engine[@"over"]=@YES;
}
- (void)loseHp:(JSValue *)amount source:(JSValue *)source { [self damage:self.player amount:amount options:nil]; }
- (void)clearPride:(JSValue *)destination { [[[self unit:destination] objectForKeyedSubscript:@"st"] deleteProperty:@"pride"];[self event:@"clearPride"]; }
- (void)detonate:(JSValue *)destination multiplier:(JSValue *)multiplier {
  JSValue *unit=[self unit:destination];NSInteger value=[self integer:unit[@"st"][@"riir"] fallback:0];
  if (value>0) {[self damage:unit amount:[JSValue valueWithObject:@(value*MAX(1,[self integer:multiplier fallback:1])) inContext:self.context] options:nil];[unit[@"st"] deleteProperty:@"riir"];}
}
- (void)charge:(JSValue *)amount { [self status:self.player key:[JSValue valueWithObject:@"charge" inContext:self.context] value:amount absolute:NO]; }
- (void)hush:(JSValue *)destination amount:(JSValue *)amount { [self status:destination key:[JSValue valueWithObject:@"hush" inContext:self.context] value:amount absolute:NO]; }
- (void)inject:(JSValue *)destination amount:(JSValue *)amount { [self status:destination key:[JSValue valueWithObject:@"inject" inContext:self.context] value:amount absolute:NO]; }
- (void)roleplay:(JSValue *)destination { [self event:@"roleplay"]; }
- (void)cancelIntent:(JSValue *)destination { [self event:@"cancelIntent"]; }
- (void)crackShell:(JSValue *)destination { [[[self unit:destination] objectForKeyedSubscript:@"st"] deleteProperty:@"shell"];[self event:@"crackShell"]; }
- (void)todo:(JSValue *)destination { [self event:@"todo"]; }
- (void)ally:(JSValue *)name action:(JSValue *)action target:(JSValue *)target { [self event:@"ally"]; }
- (JSValue *)check:(JSValue *)value { return [JSValue valueWithBool:YES inContext:self.context]; }
- (void)say:(JSValue *)speaker text:(JSValue *)text { [self event:text.toString ?: @"say"]; }
- (void)as:(JSValue *)unit callback:(JSValue *)callback { if (callback && !callback.isUndefined && !callback.isNull) [callback callWithArguments:@[]]; }
- (void)team:(JSValue *)callback { if (callback && !callback.isUndefined && !callback.isNull) [callback callWithArguments:@[]]; }
- (JSValue *)mate { return self.target; }
- (JSValue *)weakest { return self.target; }
- (JSValue *)fallen { return [JSValue valueWithNullInContext:self.context]; }
- (void)raise:(JSValue *)unit amount:(JSValue *)amount { [self event:@"raise"]; }
- (BOOL)supportsPlayFunction:(NSString *)source reason:(NSString **)reason {
  if (!source.length || [source isEqualToString:@"play(){}"] ) return YES;
  NSSet *allowed=[NSSet setWithArray:@[@"hit",@"hitAll",@"gainBlock",@"heal",@"gainEnergy",@"draw",@"status",@"setStatus",@"power",@"riir",@"strip",@"randomEnemy",@"anyAttack",@"alive",@"add",@"damage",@"loseHp",@"clearPride",@"detonate"]];
  NSSet *properties=[NSSet setWithArray:@[@"player",@"over",@"hand",@"draw_",@"discard",@"exhaust",@"flags",@"tabs",@"_enemies"]];
  NSRegularExpression *access=[NSRegularExpression regularExpressionWithPattern:@"\\be\\s*\\.\\s*([A-Za-z_$][A-Za-z0-9_$]*)" options:0 error:nil];
  NSMutableSet *unsupported=[NSMutableSet set];
  for (NSTextCheckingResult *match in [access matchesInString:source options:0 range:NSMakeRange(0,source.length)]) {
    NSString *name=[source substringWithRange:[match rangeAtIndex:1]];
    if (![allowed containsObject:name] && ![properties containsObject:name]) [unsupported addObject:name];
  }
  NSRegularExpression *pick=[NSRegularExpression regularExpressionWithPattern:@"\\bt\\s*\\.\\s*(?:pick|card|x)\\b|\\be\\s*\\[" options:0 error:nil];
  if ([pick numberOfMatchesInString:source options:0 range:NSMakeRange(0,source.length)]) [unsupported addObject:@"card selection, replay or computed engine access"];
  NSRegularExpression *global=[NSRegularExpression regularExpressionWithPattern:@"\\b(?:Yw|Zw|Qw|\\$w|qw|Ww|aT|lT|me)\\b" options:0 error:nil];
  for (NSTextCheckingResult *match in [global matchesInString:source options:0 range:NSMakeRange(0,source.length)]) [unsupported addObject:[source substringWithRange:match.range]];
  if (unsupported.count) {
    if (reason) *reason=[NSString stringWithFormat:@"unsupported original effect API: %@",[[unsupported allObjects] componentsJoinedByString:@", "]];
    return NO;
  }
  return YES;
}
- (BOOL)executePlayFunction:(NSString *)source numbers:(NSDictionary<NSString *,NSNumber *> *)numbers reason:(NSString **)reason {
  if (![self supportsPlayFunction:source reason:reason]) return NO;
  if ([source isEqualToString:@"play(){}"] || !source.length) return YES;
  self.lastError=nil;
  JSValue *function=[self.context evaluateScript:[NSString stringWithFormat:@"(%@)",source]];
  if (!function || function.isUndefined || !function.isObject || self.lastError) {
    if (reason) *reason=self.lastError ?: @"invalid original play function";
    return NO;
  }
  JSValue *context=[JSValue valueWithNewObjectInContext:self.context];
  context[@"target"]=self.target;
  context[@"n"]=numbers ?: @{};
  context[@"x"]=@0;
  context[@"card"]=[JSValue valueWithNewObjectInContext:self.context];
  NSRange arrow=[source rangeOfString:@"=>"];
  if (arrow.location==NSNotFound) { if (reason) *reason=@"unsupported original play syntax";return NO; }
  NSString *body=[[source substringFromIndex:NSMaxRange(arrow)] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  _context[@"__originalCardContext"]=context;
  NSString *callScript=[body hasPrefix:@"{"]?[NSString stringWithFormat:@"(function(){var e=engine,t=__originalCardContext;%@})()",body]:[NSString stringWithFormat:@"(function(){var e=engine,t=__originalCardContext;return %@;})()",body];
  [_context evaluateScript:callScript];
  _context[@"__originalCardContext"]=[JSValue valueWithUndefinedInContext:self.context];
  if (self.lastError) { if (reason) *reason=self.lastError;return NO; }
  return YES;
}
- (void)resetWithCardIDs:(NSArray<NSString *> *)cardIDs {
  self.rngState=UINT64_C(0x9E3779B97F4A7C15);
  [self.context evaluateScript:@"engine.hand.length=0;engine.draw_.length=0;engine.discard.length=0;engine.exhaust.length=0;engine.flags={};engine.tabs=0;engine.over=false;engine.player.st={};engine._enemies.forEach(x=>x.st={});"];
  self.player[@"hp"]=self.player[@"maxHp"] ?: @80;
  self.player[@"block"]=@0;
  self.player[@"energy"]=@3;
  self.target[@"hp"]=self.target[@"maxHp"] ?: @80;
  self.target[@"block"]=@0;
  self.target[@"alive"]=@YES;
  for (NSString *identifier in cardIDs) {
    JSValue *card=[JSValue valueWithNewObjectInContext:self.context];
    card[@"id"]=identifier ?: @"";
    [self.drawPile invokeMethod:@"push" withArguments:@[card]];
  }
  [self beginTurn];
}
- (void)beginTurn {
  self.player[@"energy"]=@3;
  [self draw:[JSValue valueWithObject:@5 inContext:self.context]];
}
- (void)endTurn {
  while (self.hand.toArray.count) {
    JSValue *card=self.hand[0];
    [self.hand invokeMethod:@"splice" withArguments:@[@0,@1]];
    [self.discardPile invokeMethod:@"push" withArguments:@[card]];
  }
  self.player[@"block"]=@0;
  [self beginTurn];
}
- (void)consumeEnergy:(NSInteger)cost {
  NSInteger value=MAX(0,[self integer:self.player[@"energy"] fallback:0]-MAX(0,cost));
  self.player[@"energy"]=@(value);
}
- (BOOL)playCardSource:(NSString *)source numbers:(NSDictionary<NSString *,NSNumber *> *)numbers cardID:(NSString *)cardID cost:(NSInteger)cost reason:(NSString **)reason {
  if (![self supportsPlayFunction:source reason:reason]) return NO;
  if (cost>[self energy]) { if (reason) *reason=@"not enough energy";return NO; }
  NSArray *cards=self.hand.toArray;
  NSUInteger selectedIndex=NSNotFound;
  for (NSUInteger i=0;i<cards.count;i++) if ([cards[i][@"id"] isEqualToString:cardID]) { selectedIndex=i;break; }
  if (selectedIndex==NSNotFound) { if (reason) *reason=@"card is not in hand";return NO; }
  JSValue *selected=self.hand[selectedIndex];
  NSInteger energyBefore=self.energy;
  [self consumeEnergy:cost];
  [self.hand invokeMethod:@"splice" withArguments:@[@(selectedIndex),@1]];
  if (![self executePlayFunction:source numbers:numbers reason:reason]) {
    self.player[@"energy"]=@(energyBefore);
    [self.hand invokeMethod:@"splice" withArguments:@[@(selectedIndex),@0,selected]];
    return NO;
  }
  [self.discardPile invokeMethod:@"push" withArguments:@[selected]];
  return YES;
}
- (void)enemyHit:(NSInteger)damage {
  [self hit:self.player amount:[JSValue valueWithObject:@(damage) inContext:self.context] options:nil];
}
- (NSArray<NSString *> *)handCardIDs {
  NSMutableArray *result=[NSMutableArray array];
  for (NSDictionary *card in self.hand.toArray) if ([card[@"id"] isKindOfClass:NSString.class]) [result addObject:card[@"id"]];
  return result;
}
- (NSArray<NSString *> *)discardCardIDs {
  NSMutableArray *result=[NSMutableArray array];
  for (NSDictionary *card in self.discardPile.toArray) if ([card[@"id"] isKindOfClass:NSString.class]) [result addObject:card[@"id"]];
  return result;
}
- (NSInteger)playerHP { return [self integer:self.player[@"hp"] fallback:0]; }
- (NSInteger)playerBlock { return [self integer:self.player[@"block"] fallback:0]; }
- (NSInteger)enemyHP { return [self integer:self.target[@"hp"] fallback:0]; }
- (NSInteger)energy { return [self integer:self.player[@"energy"] fallback:0]; }
- (NSInteger)handCount { return self.hand.toArray.count; }
- (NSInteger)discardCount { return self.discardPile.toArray.count; }
@end

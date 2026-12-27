#import "OriginalCardRuntime.h"
@class OriginalCardRuntime;
@protocol OriginalCardBridgeExport <JSExport>
JSExportAs(hit, - (void)hit:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options);
- (void)hitAll:(JSValue *)amount;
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
- (JSValue *)unit:(JSValue *)value;
- (void)hit:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options;
- (void)hitAll:(JSValue *)amount;
- (void)gainBlock:(JSValue *)first second:(JSValue *)second;
- (void)heal:(JSValue *)first second:(JSValue *)second;
- (void)gainEnergy:(JSValue *)amount;
- (void)draw:(JSValue *)amount;
- (void)status:(JSValue *)destination key:(JSValue *)key value:(JSValue *)value absolute:(BOOL)absolute;
- (void)event:(NSString *)value;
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
- (void)hitAll:(JSValue *)amount { [_runtime hitAll:amount]; }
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
@end
@implementation OriginalCardRuntime
- (instancetype)initWithPlayerHP:(NSInteger)playerHP enemyHP:(NSInteger)enemyHP energy:(NSInteger)energy {
  self=[super init];
  if (!self) return nil;
  _events=[NSMutableArray array];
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
  _engine[@"tabs"]=object();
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
- (void)event:(NSString *)value {
  [self.events addObject:value];
  if (self.events.count>64) [self.events removeObjectAtIndex:0];
}
- (void)hit:(JSValue *)destination amount:(JSValue *)amount options:(JSValue *)options {
  if (destination.isNumber) { options=amount;amount=destination;destination=self.target; }
  JSValue *unit=[self unit:destination];
  NSInteger damage=MAX(0,[self integer:amount fallback:0]);
  NSInteger repetitions=MAX(1,[self integer:options[@"times"] fallback:1]);
  for (NSInteger i=0;i<repetitions;i++) {
    NSInteger shield=MAX(0,[self integer:unit[@"block"] fallback:0]);
    NSInteger loss=MAX(0,damage-shield);
    unit[@"block"]=@(MAX(0,shield-damage));
    unit[@"hp"]=@(MAX(0,[self integer:unit[@"hp"] fallback:0]-loss));
    unit[@"alive"]=@([self integer:unit[@"hp"] fallback:0]>0);
  }
  [self event:@"hit"];
}
- (void)hitAll:(JSValue *)amount {
  for (NSUInteger i=0;i<self.engine[@"_enemies"].toArray.count;i++) {
    JSValue *unit=self.engine[@"_enemies"][i];
    if ([unit[@"alive"] toBool]) [self hit:unit amount:amount options:nil];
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
  for (NSInteger i=0;i<count && self.drawPile.toArray.count;i++) {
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
- (BOOL)supportsPlayFunction:(NSString *)source reason:(NSString **)reason {
  if (!source.length || [source isEqualToString:@"play(){}"] ) return YES;
  NSSet *allowed=[NSSet setWithArray:@[@"hit",@"hitAll",@"gainBlock",@"heal",@"gainEnergy",@"draw",@"status",@"setStatus",@"power",@"riir",@"strip",@"emit",@"randomEnemy",@"anyAttack",@"alive"]];
  NSRegularExpression *pattern=[NSRegularExpression regularExpressionWithPattern:@"\\be\\s*\\.\\s*([A-Za-z_$][A-Za-z0-9_$]*)\\s*\\(" options:0 error:nil];
  NSArray *matches=[pattern matchesInString:source options:0 range:NSMakeRange(0,source.length)];
  NSMutableSet *unsupported=[NSMutableSet set];
  for (NSTextCheckingResult *match in matches) {
    NSString *name=[source substringWithRange:[match rangeAtIndex:1]];
    if (![allowed containsObject:name]) [unsupported addObject:name];
  }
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
  NSLog(@"card probe %@",[_context evaluateScript:@"(function(){var e=engine;return [typeof engine.hit,typeof e.hit,e===engine].join(':')})()"].toString);
  NSLog(@"card call %@",callScript);
  [_context evaluateScript:callScript];
  _context[@"__originalCardContext"]=[JSValue valueWithUndefinedInContext:self.context];
  if (self.lastError) { if (reason) *reason=self.lastError;return NO; }
  return YES;
}
- (NSInteger)playerHP { return [self integer:self.player[@"hp"] fallback:0]; }
- (NSInteger)playerBlock { return [self integer:self.player[@"block"] fallback:0]; }
- (NSInteger)enemyHP { return [self integer:self.target[@"hp"] fallback:0]; }
- (NSInteger)energy { return [self integer:self.player[@"energy"] fallback:0]; }
- (NSInteger)handCount { return self.hand.toArray.count; }
- (NSInteger)discardCount { return self.discardPile.toArray.count; }
@end

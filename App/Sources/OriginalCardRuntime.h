#import <Foundation/Foundation.h>
#import <JavaScriptCore/JavaScriptCore.h>
@interface OriginalCardRuntime:NSObject
@property(nonatomic,readonly) JSContext *context;
@property(nonatomic,readonly) JSValue *engine;
@property(nonatomic,readonly) JSValue *player;
@property(nonatomic,readonly) JSValue *target;
@property(nonatomic,readonly) NSString *lastError;
- (instancetype)initWithPlayerHP:(NSInteger)playerHP enemyHP:(NSInteger)enemyHP energy:(NSInteger)energy;
- (BOOL)supportsPlayFunction:(NSString *)source reason:(NSString **)reason;
- (BOOL)executePlayFunction:(NSString *)source numbers:(NSDictionary<NSString *,NSNumber *> *)numbers reason:(NSString **)reason;
- (NSInteger)playerHP;
- (NSInteger)playerBlock;
- (NSInteger)enemyHP;
- (NSInteger)energy;
- (NSInteger)handCount;
- (NSInteger)discardCount;
- (void)resetWithCardIDs:(NSArray<NSString *> *)cardIDs;
- (void)beginTurn;
- (void)endTurn;
- (void)consumeEnergy:(NSInteger)cost;
- (BOOL)playCardSource:(NSString *)source numbers:(NSDictionary<NSString *,NSNumber *> *)numbers cardID:(NSString *)cardID cost:(NSInteger)cost reason:(NSString **)reason;
- (void)enemyHit:(NSInteger)damage;
- (NSArray<NSString *> *)handCardIDs;
- (NSArray<NSString *> *)discardCardIDs;
@end

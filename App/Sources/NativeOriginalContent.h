#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NativeOriginalContent : NSObject

@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSDictionary *> *cards;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSDictionary *> *crabs;
@property (nonatomic, readonly, copy) NSArray<NSDictionary *> *scenes;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSDictionary *> *achievements;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSString *> *strings;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, id> *flags;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, id> *packIndex;

- (nullable instancetype)initWithVerifiedInstalledContentRootURL:(NSURL *)contentRootURL error:(NSError * _Nullable * _Nullable)error NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END

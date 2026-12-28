#import <UIKit/UIKit.h>
@interface NativeCodexView:UIView
@property(nonatomic,copy) dispatch_block_t onClose;
- (instancetype)initWithEntries:(NSArray<NSDictionary *> *)entries seenIdentifiers:(NSSet<NSString *> *)seenIdentifiers;
- (instancetype)initWithEntries:(NSArray<NSDictionary *> *)entries seenIdentifiers:(NSSet<NSString *> *)seenIdentifiers selectedIdentifier:(NSString *)selectedIdentifier;
@end

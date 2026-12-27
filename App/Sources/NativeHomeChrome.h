#import <UIKit/UIKit.h>
@interface NativeHomeChrome:UIView
@property(nonatomic,copy) void (^onAction)(NSUInteger action);
@property(nonatomic,copy) void (^onClose)(void);
@property(nonatomic,copy) void (^onCarouselSelect)(NSString *identifier);
- (void)setCodexProgress:(NSUInteger)seen total:(NSUInteger)total;
- (void)setOnlineCount:(NSUInteger)count;
- (void)showToastMessage:(NSString *)message;
@end

#import <UIKit/UIKit.h>
#import "NativeTitleViewController.h"
@interface Scene:UIResponder<UIWindowSceneDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation Scene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
  self.window=[[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
  self.window.rootViewController=[NativeTitleViewController new];
  [self.window makeKeyAndVisible];
}
@end
@interface App:UIResponder<UIApplicationDelegate>
@end
@implementation App
- (UISceneConfiguration *)application:(UIApplication *)app configurationForConnectingSceneSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
  UISceneConfiguration *config=[[UISceneConfiguration alloc] initWithName:@"Game" sessionRole:session.role];
  config.delegateClass=Scene.class;
  return config;
}
@end
int main(int argc,char **argv) {
  @autoreleasepool { return UIApplicationMain(argc,argv,nil,NSStringFromClass(App.class)); }
}

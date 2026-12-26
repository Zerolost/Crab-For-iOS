#import <UIKit/UIKit.h>
#import <ImageIO/ImageIO.h>
#import <CommonCrypto/CommonDigest.h>
#import "Battle.h"
static UIImage *sprite(NSData *data,NSData *expected) {
  if (!data.length || data.length>150000) return nil;
  unsigned char hash[32];
  CC_SHA256(data.bytes,(CC_LONG)data.length,hash);
  if (![[NSData dataWithBytes:hash length:32] isEqual:expected]) return nil;
  CGImageSourceRef src=CGImageSourceCreateWithData((__bridge CFDataRef)data,NULL);
  if (!src) return nil;
  NSDictionary *opts=@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,(__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@512};
  CGImageRef img=CGImageSourceCreateThumbnailAtIndex(src,0,(__bridge CFDictionaryRef)opts);
  CFRelease(src);
  if (!img) return nil;
  UIImage *result=[UIImage imageWithCGImage:img];
  CGImageRelease(img);
  return result;
}
@interface Game:UIViewController {
  Battle b;
  int level;
  UILabel *titleLine,*left,*right,*note;
  UIImageView *hero,*foe;
  UIStackView *buttons;
  NSArray<NSString *> *names;
  NSDictionary *assets;
  NSURLSessionDownloadTask *task;
  int revision;
}
@end
@implementation Game
- (BOOL)prefersStatusBarHidden { return YES; }
- (UILabel *)label:(CGFloat)size {
  UILabel *v=[UILabel new];
  v.font=[UIFont systemFontOfSize:size weight:UIFontWeightBold];
  v.textColor=UIColor.whiteColor;
  v.textAlignment=NSTextAlignmentCenter;
  v.adjustsFontSizeToFitWidth=YES;
  v.minimumScaleFactor=.55;
  [self.view addSubview:v];
  return v;
}
- (UIImage *)local:(NSString *)name {
  return sprite([NSData dataWithContentsOfURL:[NSBundle.mainBundle URLForResource:name withExtension:@"webp"]],assets[name][@"hash"]);
}
- (void)loadFoe {
  [task cancel];
  int token=++revision;
  NSString *name=names[level];
  NSDictionary *info=assets[name];
  NSURL *cache=[[NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject URLByAppendingPathComponent:name];
  foe.image=[self local:@"bash"];
  note.text=@"";
  if (!level) return;
  UIImage *saved=sprite([NSData dataWithContentsOfURL:cache],info[@"hash"]);
  if (saved) { foe.image=saved; return; }
  note.text=@"正在获取角色贴图…";
  task=[NSURLSession.sharedSession downloadTaskWithURL:[NSURL URLWithString:info[@"url"]] completionHandler:^(NSURL *url,NSURLResponse *response,NSError *error){
    NSData *data=url && !error && [(NSHTTPURLResponse *)response statusCode]==200 ? [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil]:nil;
    UIImage *image=sprite(data,info[@"hash"]);
    if (image) [data writeToURL:cache atomically:YES];
    dispatch_async(dispatch_get_main_queue(),^{
      if (token!=self->revision) return;
      if (image) self->foe.image=image;
      self->note.text=image?@"":@"贴图不可用，使用离线形象";
    });
  }];
  [task resume];
}
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor=[UIColor colorWithRed:.055 green:.105 blue:.18 alpha:1];
  names=@[@"bash",@"android",@"angular",@"archlinux",@"cloudflare",@"bsod"];
  assets=[NSDictionary dictionaryWithContentsOfURL:[NSBundle.mainBundle URLForResource:@"assets" withExtension:@"plist"]];
  titleLine=[self label:19]; left=[self label:16]; right=[self label:16]; note=[self label:12];
  titleLine.textColor=UIColor.systemMintColor;
  hero=[[UIImageView alloc] initWithImage:[self local:@"ferris"]];
  foe=[UIImageView new];
  for (UIImageView *v in @[hero,foe]) { v.contentMode=UIViewContentModeScaleAspectFit; [self.view addSubview:v]; }
  buttons=[UIStackView new]; buttons.spacing=8; buttons.distribution=UIStackViewDistributionFillEqually;
  [self.view addSubview:buttons];
  for (int i=0;i<4;i++) {
    UIButtonConfiguration *c=[UIButtonConfiguration filledButtonConfiguration];
    c.baseBackgroundColor=@[UIColor.systemOrangeColor,UIColor.systemIndigoColor,UIColor.systemTealColor,UIColor.systemBlueColor][i];
    c.title=@[@"攻击  6 · 1能",@"重击  14 · 2能",@"格挡  6 · 1能",@"结束回合"][i];
    UIButton *v=[UIButton buttonWithConfiguration:c primaryAction:nil];
    v.tag=i; v.titleLabel.adjustsFontSizeToFitWidth=YES;
    [v addTarget:self action:@selector(act:) forControlEvents:UIControlEventTouchUpInside];
    [buttons addArrangedSubview:v];
  }
  [self begin];
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  CGRect r=self.view.safeAreaLayoutGuide.layoutFrame;
  CGFloat x=r.origin.x+12,y=r.origin.y,w=r.size.width-24,h=r.size.height;
  titleLine.frame=CGRectMake(x,y,w,32);
  hero.frame=CGRectMake(x,y+34,w*.45,h-149);
  foe.frame=CGRectMake(x+w*.55,y+34,w*.45,h-149);
  left.frame=CGRectMake(x,y+h-113,w*.48,24);
  right.frame=CGRectMake(x+w*.52,y+h-113,w*.48,24);
  note.frame=CGRectMake(x,y+h-90,w,20);
  buttons.frame=CGRectMake(x,y+h-65,w,56);
}
- (int)incoming { return 7+level+(b.turn%3==0?5:0); }
- (void)begin {
  NSUserDefaults *s=NSUserDefaults.standardUserDefaults;
  level=(int)[s integerForKey:@"stage"];
  if (level<0 || level>=6) level=0;
  b=(Battle){36,32+level*10,0,0,3,1};
  [self loadFoe]; [self draw];
}
- (void)draw {
  BOOL done=!b.hp || !b.enemy;
  titleLine.text=done?(!b.hp?@"挑战失败":level==5?@"六场全胜":@"本场胜利"):[NSString stringWithFormat:@"试炼 %d / 6     ·     回合 %d     ·     能量 %d / 3",level+1,b.turn,b.energy];
  left.text=[NSString stringWithFormat:@"Ferris    生命 %d    格挡 %d",b.hp,b.shield];
  right.text=[NSString stringWithFormat:@"%@    生命 %d    攻击 %d",names[level].uppercaseString,b.enemy,[self incoming]];
  for (UIButton *v in buttons.arrangedSubviews) {
    if (v.tag==3) [v setTitle:done?(!b.hp?@"重试":level==5?@"再来一轮":@"下一关"):@"结束回合" forState:UIControlStateNormal];
    else v.enabled=!done && b.energy>=(v.tag==1?2:1);
  }
}
- (void)act:(UIButton *)v {
  if (!b.hp || !b.enemy) {
    if (v.tag==3) {
      if (!b.enemy) [NSUserDefaults.standardUserDefaults setInteger:(level+1)%6 forKey:@"stage"];
      [self begin];
    }
    return;
  }
  if (v.tag==3) endTurn(&b,[self incoming]);
  else if (!play(&b,v.tag==1?2:1,v.tag==1?14:6,v.tag==2)) return;
  UIImageView *actor=v.tag==3?foe:hero;
  [UIView animateWithDuration:.12 animations:^{ actor.transform=CGAffineTransformMakeTranslation(v.tag==3?-22:22,-6); } completion:^(BOOL finished){
    [UIView animateWithDuration:.16 animations:^{ actor.transform=CGAffineTransformIdentity; }];
  }];
  [self draw];
}
@end
@interface Scene : UIResponder <UIWindowSceneDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation Scene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
  self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
  self.window.rootViewController = [Game new];
  [self.window makeKeyAndVisible];
}
@end
@interface App : UIResponder <UIApplicationDelegate>
@end
@implementation App
- (UISceneConfiguration *)application:(UIApplication *)app configurationForConnectingSceneSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
  UISceneConfiguration *config = [[UISceneConfiguration alloc] initWithName:@"Game" sessionRole:session.role];
  config.delegateClass = Scene.class;
  return config;
}
@end
int main(int argc, char **argv) {
  @autoreleasepool { return UIApplicationMain(argc,argv,nil,NSStringFromClass(App.class)); }
}

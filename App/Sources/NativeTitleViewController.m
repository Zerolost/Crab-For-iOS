#import "NativeTitleViewController.h"
#import "NativeHomeChrome.h"
#import "NativeCodexView.h"
#import "NativeLauncherViewController.h"

@interface NativeTitleViewController ()
@property(nonatomic,strong) NativeHomeChrome *homeChrome;
@property(nonatomic,strong) NativeCodexView *codexView;
@property(nonatomic,copy) NSArray<NSDictionary *> *codexEntries;
@property(nonatomic,copy) NSSet<NSString *> *seenIdentifiers;
@end

@implementation NativeTitleViewController

- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor=[UIColor colorWithRed:247.0/255 green:248.0/255 blue:250.0/255 alpha:1];
  self.seenIdentifiers=[NSSet setWithObject:@"ferris"];
  [self loadCodexEntries];
  NativeHomeChrome *home=[[NativeHomeChrome alloc] initWithFrame:CGRectZero];
  self.homeChrome=home;
  home.accessibilityIdentifier=@"home.root";
  home.translatesAutoresizingMaskIntoConstraints=NO;
  [self.view addSubview:home];
  [NSLayoutConstraint activateConstraints:@[
    [home.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
    [home.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
    [home.topAnchor constraintEqualToAnchor:self.view.topAnchor],
    [home.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor]
  ]];
  [home setCodexProgress:self.seenIdentifiers.count total:self.codexEntries.count];
  __weak NativeTitleViewController *weakSelf=self;
  home.onAction=^(NSUInteger action){
    NativeTitleViewController *strongSelf=weakSelf;
    if (!strongSelf) return;
    if (action==3) {
      [strongSelf openCodexForIdentifier:@"ferris"];
      return;
    }
    if (action==4) {
      [strongSelf openContentLauncher];
      return;
    }
    [strongSelf showBlockedAction:action];
  };
  home.onCarouselSelect=^(NSString *identifier){
    NativeTitleViewController *strongSelf=weakSelf;
    if (!strongSelf) return;
    NSString *selected=[strongSelf.seenIdentifiers containsObject:identifier]?identifier:@"ferris";
    [strongSelf openCodexForIdentifier:selected];
  };
  home.onClose=^{
    NativeTitleViewController *strongSelf=weakSelf;
    [strongSelf showMessage:@"iOS 系统管理应用退出" detail:@"请使用系统手势收起或关闭应用。"];
  };
}

- (void)loadCodexEntries {
  NSURL *url=[NSBundle.mainBundle URLForResource:@"title-crabs" withExtension:@"json" subdirectory:@"TitleAssets"];
  NSData *data=url?[NSData dataWithContentsOfURL:url]:nil;
  id root=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
  id entries=[root isKindOfClass:NSDictionary.class]?root[@"entries"]:nil;
  self.codexEntries=[entries isKindOfClass:NSArray.class]?entries:@[];
}

- (void)openContentLauncher {
  if (self.presentedViewController) return;
  NativeLauncherViewController *launcher=[NativeLauncherViewController new];
  launcher.title=@"内容获取与验证";
  UIBarButtonItem *close=[[UIBarButtonItem alloc] initWithTitle:@"完成" style:UIBarButtonItemStyleDone target:self action:@selector(closeContentLauncher)];
  close.accessibilityIdentifier=@"content-launcher.close";
  launcher.navigationItem.rightBarButtonItem=close;
  UINavigationController *navigation=[[UINavigationController alloc] initWithRootViewController:launcher];
  navigation.modalPresentationStyle=UIModalPresentationPageSheet;
  [self presentViewController:navigation animated:YES completion:nil];
}

- (void)closeContentLauncher {
  [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)openCodexForIdentifier:(NSString *)identifier {
  if (self.codexView || self.codexEntries.count==0) return;
  NativeCodexView *codex=[[NativeCodexView alloc] initWithEntries:self.codexEntries seenIdentifiers:self.seenIdentifiers selectedIdentifier:identifier];
  self.codexView=codex;
  codex.translatesAutoresizingMaskIntoConstraints=NO;
  __weak NativeTitleViewController *weakSelf=self;
  codex.onClose=^{
    NativeTitleViewController *strongSelf=weakSelf;
    if (!strongSelf) return;
    [strongSelf.codexView removeFromSuperview];
    strongSelf.codexView=nil;
    [strongSelf.homeChrome setContentActive:YES];
  };
  [self.view addSubview:codex];
  [NSLayoutConstraint activateConstraints:@[
    [codex.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
    [codex.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
    [codex.topAnchor constraintEqualToAnchor:self.view.topAnchor],
    [codex.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor]
  ]];
  [self.homeChrome setContentActive:NO];
}

- (void)showBlockedAction:(NSUInteger)action {
  NSArray<NSString *> *messages=@[
    @"原生游戏运行时尚未完成，已阻止进入。",
    @"多人房间与同步运行时尚未移植。",
    @"账号和在线存档尚未移植。",
    @"螃蟹图鉴",
    @"线上资源闭包及分发许可尚未验证，下载保持关闭。",
    @"原版设置项尚未完整移植。",
    @"TODO 窗口尚未移植。",
    @"请使用 iOS 系统手势收起应用。"
  ];
  NSString *message=action<messages.count?messages[action]:@"此操作尚未移植。";
  [self showMessage:@"功能尚未对齐" detail:message];
}

- (void)showMessage:(NSString *)title detail:(NSString *)detail {
  if (self.presentedViewController) return;
  UIAlertController *alert=[UIAlertController alertControllerWithTitle:title message:detail preferredStyle:UIAlertControllerStyleAlert];
  [alert addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
  [self presentViewController:alert animated:YES completion:nil];
}

- (void)viewWillAppear:(BOOL)animated {
  [super viewWillAppear:animated];
  [self.homeChrome setContentActive:self.codexView==nil];
}

- (void)viewWillDisappear:(BOOL)animated {
  [self.homeChrome setContentActive:NO];
  [super viewWillDisappear:animated];
}

@end

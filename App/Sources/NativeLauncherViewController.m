#import "NativeLauncherViewController.h"
#import "NativeContentStore.h"
#import "NativeOriginalContent.h"

@interface NativeLauncherViewController ()
@property(nonatomic,strong) NativeContentStore *contentStore;
@property(nonatomic,strong) NativeOriginalContent *originalContent;
@property(nonatomic,strong) UILabel *stateLabel;
@property(nonatomic,strong) UILabel *detailLabel;
@property(nonatomic,strong) UIButton *retryButton;
@property(nonatomic,strong) UIProgressView *progressView;
@property(nonatomic) NSUInteger completedFiles;
@property(nonatomic) NSUInteger totalFiles;
@property(nonatomic) uint64_t completedBytes;
@property(nonatomic) uint64_t totalBytes;
@end

@implementation NativeLauncherViewController

- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor=[UIColor colorWithRed:.045 green:.07 blue:.13 alpha:1];
  UILabel *title=[[UILabel alloc] initWithFrame:CGRectZero];
  title.text=@"钓蟹大冒险";
  title.font=[UIFont systemFontOfSize:34 weight:UIFontWeightBold];
  title.textColor=UIColor.systemMintColor;
  title.textAlignment=NSTextAlignmentCenter;
  title.accessibilityIdentifier=@"launcher.title";
  self.stateLabel=[[UILabel alloc] initWithFrame:CGRectZero];
  self.stateLabel.font=[UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
  self.stateLabel.textColor=UIColor.whiteColor;
  self.stateLabel.textAlignment=NSTextAlignmentCenter;
  self.stateLabel.numberOfLines=0;
  self.stateLabel.accessibilityIdentifier=@"launcher.state";
  self.detailLabel=[[UILabel alloc] initWithFrame:CGRectZero];
  self.detailLabel.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
  self.detailLabel.textColor=UIColor.secondaryLabelColor;
  self.detailLabel.textAlignment=NSTextAlignmentCenter;
  self.detailLabel.numberOfLines=0;
  self.detailLabel.accessibilityIdentifier=@"launcher.detail";
  self.progressView=[[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
  self.progressView.progressTintColor=UIColor.systemMintColor;
  self.progressView.trackTintColor=[UIColor colorWithWhite:1 alpha:.16];
  self.progressView.hidden=YES;
  self.progressView.accessibilityIdentifier=@"launcher.progress";
  self.retryButton=[UIButton buttonWithType:UIButtonTypeSystem];
  UIButtonConfiguration *buttonConfiguration=[UIButtonConfiguration filledButtonConfiguration];
  buttonConfiguration.title=@"获取并验证GitHub内容";
  buttonConfiguration.baseBackgroundColor=UIColor.systemMintColor;
  buttonConfiguration.baseForegroundColor=UIColor.blackColor;
  buttonConfiguration.cornerStyle=UIButtonConfigurationCornerStyleMedium;
  buttonConfiguration.contentInsets=NSDirectionalEdgeInsetsMake(14,24,14,24);
  self.retryButton.configuration=buttonConfiguration;
  self.retryButton.titleLabel.font=[UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
  self.retryButton.accessibilityIdentifier=@"launcher.retry";
  [self.retryButton addTarget:self action:@selector(startContentDownload) forControlEvents:UIControlEventTouchUpInside];
  UIStackView *stack=[[UIStackView alloc] initWithArrangedSubviews:@[title,self.stateLabel,self.detailLabel,self.progressView,self.retryButton]];
  stack.axis=UILayoutConstraintAxisVertical;
  stack.alignment=UIStackViewAlignmentFill;
  stack.distribution=UIStackViewDistributionEqualSpacing;
  stack.spacing=20;
  stack.translatesAutoresizingMaskIntoConstraints=NO;
  [self.view addSubview:stack];
  [NSLayoutConstraint activateConstraints:@[
    [stack.centerXAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.centerXAnchor],
    [stack.centerYAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.centerYAnchor],
    [stack.widthAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.widthAnchor multiplier:.78],
    [stack.widthAnchor constraintGreaterThanOrEqualToConstant:320],
    [self.progressView.heightAnchor constraintEqualToConstant:4]
  ]];
  NSError *error=nil;
  self.contentStore=[[NativeContentStore alloc] initWithBundle:NSBundle.mainBundle error:&error];
  if (!self.contentStore) {
    self.stateLabel.text=@"内容清单无法验证";
    self.detailLabel.text=error.localizedDescription ?: @"无法读取应用内的内容描述。";
    self.retryButton.enabled=NO;
    self.retryButton.alpha=.55;
    return;
  }
  [self checkContent];
}

- (void)startContentDownload {
  if (!self.contentStore) return;
  self.retryButton.enabled=NO;
  self.progressView.hidden=NO;
  self.stateLabel.text=@"正在检查GitHub内容来源";
  self.detailLabel.text=@"只会下载清单中经验证的完整内容。";
  __weak NativeLauncherViewController *weakSelf=self;
  NSError *error=nil;
  BOOL started=[self.contentStore startDownloadWithProgress:^(NativeContentStoreStatus status, NSUInteger completedFiles, NSUInteger totalFiles, uint64_t completedBytes, uint64_t totalBytes) {
    NativeLauncherViewController *strongSelf=weakSelf;
    if (!strongSelf) return;
    dispatch_async(dispatch_get_main_queue(),^{
      [strongSelf updateProgress:status completedFiles:completedFiles totalFiles:totalFiles completedBytes:completedBytes totalBytes:totalBytes];
    });
  } completion:^(NativeContentStoreStatus status, NSError *completionError) {
    NativeLauncherViewController *strongSelf=weakSelf;
    if (!strongSelf) return;
    dispatch_async(dispatch_get_main_queue(),^{
      strongSelf.retryButton.enabled=YES;
      if (status==NativeContentStoreStatusStaging) {
        NSError *activationError=nil;
        if (![strongSelf.contentStore activateStagedContent:&activationError]) {
          strongSelf.stateLabel.text=@"完整内容未能安全启用";
          strongSelf.detailLabel.text=activationError.localizedDescription ?: @"原活动版本保持不变。";
          return;
        }
        [strongSelf checkContent];
        return;
      }
      strongSelf.stateLabel.text=status==NativeContentStoreStatusPartial ? @"内容不完整，无法启动" : @"内容下载未完成";
      strongSelf.detailLabel.text=completionError.localizedDescription ?: @"原生运行时不会启动部分内容。";
    });
  } error:&error];
  if (!started) {
    self.progressView.hidden=YES;
    self.retryButton.enabled=YES;
    self.stateLabel.text=@"内容下载被安全门禁阻止";
    self.detailLabel.text=error.localizedDescription ?: @"当前GitHub文件树可验证，但内容未完整且传输权限关闭。";
  }
}

- (void)checkContent {
  NSError *error=nil;
  NativeContentStoreStatus status=[self.contentStore checkInstalledContent:&error];
  self.progressView.hidden=YES;
  self.retryButton.enabled=YES;
  self.retryButton.alpha=1;
  if (self.contentStore.isLaunchAuthorized && (status==NativeContentStoreStatusReady || status==NativeContentStoreStatusOfflineReady)) {
    NSError *catalogError=nil;
    NSURL *contentRoot=self.contentStore.installedContentRootURL;
    self.originalContent=contentRoot ? [[NativeOriginalContent alloc] initWithVerifiedInstalledContentRootURL:contentRoot error:&catalogError] : nil;
    if (!self.originalContent) {
      self.stateLabel.text=@"已安装内容读取失败";
      self.detailLabel.text=catalogError.localizedDescription ?: @"缺少已验证的内容根目录。";
      self.retryButton.enabled=NO;
      self.retryButton.alpha=.55;
      return;
    }
    self.stateLabel.text=@"原版内容表已校验";
    self.detailLabel.text=[NSString stringWithFormat:@"%lu 卡牌 · %lu 螃蟹 · %lu 场景 · %lu 成就。原生玩法与渲染仍未通过完整对齐；不会启动旧演示。",(unsigned long)self.originalContent.cards.count,(unsigned long)self.originalContent.crabs.count,(unsigned long)self.originalContent.scenes.count,(unsigned long)self.originalContent.achievements.count];
    self.retryButton.enabled=NO;
    self.retryButton.alpha=.55;
    return;
  }
  if (status==NativeContentStoreStatusPartial) {
    self.stateLabel.text=@"内容下载已阻断";
    self.detailLabel.text=error.localizedDescription ?: @"GitHub 来源身份未验证、内容清单不完整，或媒体授权尚待核实。请勿使用部分内容启动。";
    return;
  }
  self.stateLabel.text=@"尚无可启动的完整内容";
  if (self.contentStore.completionBlockers.count>0) {
    self.detailLabel.text=[NSString stringWithFormat:@"当前固定GitHub快照与live内容未对齐：\n• %@",[self.contentStore.completionBlockers componentsJoinedByString:@"\n• "]];
  } else {
    self.detailLabel.text=error.localizedDescription ?: @"启动器将只运行经验证的完整原生内容。当前不回退到应用内旧演示。";
  }
}

- (void)updateProgress:(NativeContentStoreStatus)status completedFiles:(NSUInteger)completedFiles totalFiles:(NSUInteger)totalFiles completedBytes:(uint64_t)completedBytes totalBytes:(uint64_t)totalBytes {
  self.completedFiles=completedFiles;
  self.totalFiles=totalFiles;
  self.completedBytes=completedBytes;
  self.totalBytes=totalBytes;
  self.progressView.hidden=NO;
  float value=totalBytes ? (float)((double)completedBytes/(double)totalBytes) : 0;
  [self.progressView setProgress:MAX(0,MIN(1,value)) animated:YES];
  self.stateLabel.text=status==NativeContentStoreStatusVerifying ? @"正在验证内容" : @"正在从GitHub获取内容";
  self.detailLabel.text=[NSString stringWithFormat:@"%lu/%lu 个文件 · %.1f / %.1f MB",(unsigned long)completedFiles,(unsigned long)totalFiles,(double)completedBytes/1048576.0,(double)totalBytes/1048576.0];
}

@end

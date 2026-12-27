#import "NativeGame.h"
#import <ImageIO/ImageIO.h>
#import <CommonCrypto/CommonDigest.h>
static UIImage *verifiedImage(NSData *data,NSData *expected) {
  if (!data.length || data.length>150000) return nil;
  if (expected.length==32) {
    unsigned char hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes,(CC_LONG)data.length,hash);
    if (![[NSData dataWithBytes:hash length:sizeof(hash)] isEqualToData:expected]) return nil;
  }
  CGImageSourceRef source=CGImageSourceCreateWithData((__bridge CFDataRef)data,NULL);
  if (!source) return nil;
  NSDictionary *options=@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,(__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@512,(__bridge NSString *)kCGImageSourceShouldCache:@NO};
  CGImageRef image=CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)options);
  CFRelease(source);
  if (!image) return nil;
  UIImage *result=[UIImage imageWithCGImage:image];
  CGImageRelease(image);
  return result;
}
@implementation NativeGame
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return YES; }
- (NSString *)localized:(id)value {
  if ([value isKindOfClass:NSString.class]) return value;
  if (![value isKindOfClass:NSDictionary.class]) return @"";
  NSDictionary *entry=value;
  return entry[language] ?: entry[@"zh_hans"] ?: entry.allValues.firstObject ?: @"";
}
- (NSString *)text:(NSString *)key { return [self localized:stringsByKey[key] ?: key]; }
- (void)setLanguage:(uint8_t)value {
  game.language=value%3;
  language=@[@"zh_hans",@"zh_hant",@"en"][game.language];
}
- (UILabel *)label:(CGFloat)size weight:(UIFontWeight)weight {
  UILabel *v=[UILabel new];
  v.font=[UIFont systemFontOfSize:size weight:weight];
  v.textColor=UIColor.whiteColor;
  v.adjustsFontSizeToFitWidth=YES;
  v.minimumScaleFactor=.6;
  v.numberOfLines=0;
  return v;
}
- (void)loadContent {
  NSString *preferred=NSLocale.preferredLanguages.firstObject ?: @"zh-Hans";
  language=[preferred.lowercaseString hasPrefix:@"en"]?@"en":[preferred.lowercaseString containsString:@"hant"]?@"zh_hant":@"zh_hans";
  NSURL *url=[NSBundle.mainBundle URLForResource:@"rattle-content" withExtension:@"json"];
  NSData *data=url?[NSData dataWithContentsOfURL:url]:nil;
  id parsed=data?[NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingFragmentsAllowed error:nil]:nil;
  content=[parsed isKindOfClass:NSDictionary.class]?parsed:@{};
  NSURL *catalogURL=[NSBundle.mainBundle URLForResource:@"original-catalog" withExtension:@"json"];
  NSData *catalogData=catalogURL?[NSData dataWithContentsOfURL:catalogURL options:NSDataReadingMappedIfSafe error:nil]:nil;
  id catalog=catalogData?[NSJSONSerialization JSONObjectWithData:catalogData options:NSJSONReadingFragmentsAllowed error:nil]:nil;
  originalCatalog=[catalog isKindOfClass:NSDictionary.class]?catalog:@{};
  assets=[NSDictionary dictionaryWithContentsOfURL:[NSBundle.mainBundle URLForResource:@"assets" withExtension:@"plist"]] ?: @{};
  stringsByKey=[NSMutableDictionary dictionary];
  for (NSDictionary *entry in content[@"strings"] ?: @[]) if (entry[@"key"]) stringsByKey[entry[@"key"]]=entry;
  NSMutableDictionary *crabs=[NSMutableDictionary dictionary];
  for (NSDictionary *entry in content[@"crabs"] ?: @[]) if (entry[@"id"]) crabs[entry[@"id"]]=entry;
  crabsByID=crabs;
}
- (UIImage *)localImage:(NSString *)name {
  NSDictionary *entry=assets[name];
  NSURL *url=[NSBundle.mainBundle URLForResource:name withExtension:@"webp"];
  return verifiedImage(url?[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil]:nil,entry[@"hash"]);
}
- (void)loadImageNamed:(NSString *)name {
  if (![name isKindOfClass:NSString.class] || !name.length) {
    [task cancel];task=nil;assetRevision++;activeFoe=nil;foe.image=nil;foe.hidden=YES;return;
  }
  if ([activeFoe isEqualToString:name] && foe.image) return;
  [task cancel];task=nil;
  NSUInteger revision=++assetRevision;
  activeFoe=[name copy];
  NSDictionary *entry=assets[name];
  UIImage *local=[self localImage:name];
  if (local) { foe.image=local;foe.hidden=NO;noteLine.text=@"";return; }
  foe.image=[self localImage:@"ferris"];
  foe.hidden=NO;
  NSURL *cacheRoot=[[NSFileManager defaultManager] URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
  NSURL *cache=[cacheRoot URLByAppendingPathComponent:[name stringByAppendingString:@".webp"]];
  UIImage *cached=verifiedImage([NSData dataWithContentsOfURL:cache options:NSDataReadingMappedIfSafe error:nil],entry[@"hash"]);
  if (cached) { foe.image=cached;return; }
  NSURL *remote=[NSURL URLWithString:entry[@"url"] ?: @""];
  if (!remote || ![remote.scheme isEqualToString:@"https"]) { noteLine.text=[self text:@"connectFail"];return; }
  noteLine.text=[self text:@"connecting"];
  task=[NSURLSession.sharedSession downloadTaskWithURL:remote completionHandler:^(NSURL *temporary,NSURLResponse *response,NSError *error) {
    NSHTTPURLResponse *http=(NSHTTPURLResponse *)response;
    NSData *bytes=temporary && !error && http.statusCode==200?[NSData dataWithContentsOfURL:temporary options:NSDataReadingMappedIfSafe error:nil]:nil;
    UIImage *image=verifiedImage(bytes,entry[@"hash"]);
    if (image) [bytes writeToURL:cache atomically:YES];
    dispatch_async(dispatch_get_main_queue(),^{
      if (revision!=self->assetRevision || ![self->activeFoe isEqualToString:name]) return;
      if (image) self->foe.image=image;
      self->noteLine.text=image?@"":[self text:@"connectFail"];
    });
  }];
  [task resume];
}
- (void)setAction:(NSUInteger)index title:(NSString *)title subtitle:(NSString *)subtitle enabled:(BOOL)enabled color:(UIColor *)color {
  if (index>=actions.count) return;
  UIButton *button=actions[index];
  button.hidden=!title.length;
  button.enabled=enabled;
  UIButtonConfiguration *configuration=[UIButtonConfiguration filledButtonConfiguration];
  configuration.title=title ?: @"";
  configuration.subtitle=subtitle.length?subtitle:nil;
  configuration.cornerStyle=UIButtonConfigurationCornerStyleCapsule;
  configuration.contentInsets=NSDirectionalEdgeInsetsMake(6,9,6,9);
  configuration.baseBackgroundColor=color;
  configuration.baseForegroundColor=UIColor.whiteColor;
  button.configuration=configuration;
  button.accessibilityLabel=subtitle.length?[NSString stringWithFormat:@"%@. %@",title,subtitle]:title;
}
- (void)hideActionsFrom:(NSUInteger)first {
  for (NSUInteger i=first;i<actions.count;i++) [self setAction:i title:@"" subtitle:nil enabled:NO color:UIColor.clearColor];
}
- (void)saveGame {
  uint8_t bytes[RATTLE_SAVE_LEN];
  if (!rattle_encode(&game,bytes)) return;
  NSData *data=[NSData dataWithBytes:bytes length:sizeof(bytes)];
  [NSUserDefaults.standardUserDefaults setObject:data forKey:@"rattle-native-save-v3"];
  savedGame=game;
  hasSaved=YES;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  [self loadContent];
  rattle_init(&game);
  game.language=[language isEqualToString:@"zh_hant"]?1:[language isEqualToString:@"en"]?2:0;
  NSData *stored=[NSUserDefaults.standardUserDefaults dataForKey:@"rattle-native-save-v3"];
  if (stored.length==RATTLE_SAVE_LEN && rattle_decode(&savedGame,stored.bytes)) hasSaved=YES;
  self.view.backgroundColor=[UIColor colorWithRed:.045 green:.07 blue:.13 alpha:1];
  titleLine=[self label:20 weight:UIFontWeightBold];titleLine.textColor=UIColor.systemMintColor;titleLine.textAlignment=NSTextAlignmentCenter;
  statusLine=[self label:15 weight:UIFontWeightSemibold];statusLine.textAlignment=NSTextAlignmentCenter;
  speakerLine=[self label:14 weight:UIFontWeightBold];speakerLine.textColor=UIColor.systemMintColor;speakerLine.textAlignment=NSTextAlignmentCenter;
  storyLine=[self label:16 weight:UIFontWeightMedium];storyLine.textAlignment=NSTextAlignmentCenter;storyLine.numberOfLines=3;
  noteLine=[self label:12 weight:UIFontWeightRegular];noteLine.textColor=UIColor.secondaryLabelColor;noteLine.textAlignment=NSTextAlignmentCenter;
  storyPanel=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
  storyPanel.layer.cornerRadius=18;storyPanel.clipsToBounds=YES;storyPanel.layer.borderWidth=1;storyPanel.layer.borderColor=[UIColor.systemMintColor colorWithAlphaComponent:.45].CGColor;
  [storyPanel.contentView addSubview:speakerLine];[storyPanel.contentView addSubview:storyLine];
  hero=[[UIImageView alloc] initWithImage:[self localImage:@"ferris"]];foe=[UIImageView new];nativeStage=[[NativeStage alloc] initWithFrame:CGRectZero];
  for (UIImageView *image in @[hero,foe]) { image.contentMode=UIViewContentModeScaleAspectFit;image.clipsToBounds=YES; }
  buttons=[UIStackView new];buttons.axis=UILayoutConstraintAxisHorizontal;buttons.alignment=UIStackViewAlignmentFill;buttons.distribution=UIStackViewDistributionFillEqually;buttons.spacing=8;
  actions=[NSMutableArray array];
  for (NSUInteger i=0;i<6;i++) { UIButton *button=[UIButton buttonWithType:UIButtonTypeSystem];button.tag=(NSInteger)i;[button addTarget:self action:@selector(performAction:) forControlEvents:UIControlEventTouchUpInside];[actions addObject:button];[buttons addArrangedSubview:button]; }
  collectionScroll=[UIScrollView new];collectionScroll.alwaysBounceVertical=YES;collectionText=[self label:15 weight:UIFontWeightMedium];collectionText.textAlignment=NSTextAlignmentNatural;[collectionScroll addSubview:collectionText];collectionScroll.hidden=YES;
  for (UIView *view in @[nativeStage,titleLine,statusLine,storyPanel,hero,foe,collectionScroll,buttons,noteLine]) [self.view addSubview:view];
  [self render];
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  CGRect frame=self.view.safeAreaLayoutGuide.layoutFrame;
  CGFloat x=frame.origin.x+12,y=frame.origin.y,w=frame.size.width-24,h=frame.size.height;
  titleLine.frame=CGRectMake(x,y,w,30);
  nativeStage.frame=CGRectMake(x,y+34,w,h-190);
  hero.frame=CGRectMake(x+w*.04,y+34,w*.42,h-190);
  foe.frame=CGRectMake(x+w*.54,y+34,w*.42,h-190);
  statusLine.frame=CGRectMake(x,y+h-166,w,24);
  storyPanel.frame=CGRectMake(x+4,y+h-142,w-8,84);
  speakerLine.frame=CGRectMake(10,5,w-28,18);
  storyLine.frame=CGRectMake(12,22,w-32,57);
  collectionScroll.frame=CGRectMake(x+8,y+38,w-16,h-106);
  buttons.frame=CGRectMake(x,y+h-54,w,49);
  noteLine.frame=CGRectMake(x,y+h-3,w,16);
}
- (NSString *)speakerName:(NSString *)speaker {
  NSDictionary *crab=crabsByID[speaker];
  return crab?[self localized:crab[@"name"]]:speaker;
}
- (NSString *)cardName:(NSUInteger)index {
  NSArray *cards=content[@"cards"];
  return index<cards.count?[self localized:cards[index][@"name"]]:@"";
}
- (NSString *)cardDescription:(NSUInteger)index {
  NSArray *cards=content[@"cards"];
  if (index>=cards.count) return @"";
  const RattleCardSpec *rules=rattle_card(index);
  NSString *value=[self localized:cards[index][@"text"]];
  for (NSArray *pair in @[@[@"{d}",@(rules->damage)],@[@"{b}",@(rules->block)],@[@"{h}",@(rules->heal)]]) value=[value stringByReplacingOccurrencesOfString:pair[0] withString:[pair[1] stringValue]];
  return value;
}
- (NSString *)cardSubtitle:(NSUInteger)index {
  const RattleCardSpec *rules=rattle_card(index);
  return [NSString stringWithFormat:@"%u能 · %@",(unsigned)rules->cost,[self cardDescription:index]];
}
- (void)showCollection:(NSString *)value {
  collectionText.text=value;
  CGFloat width=MAX(0,collectionScroll.bounds.size.width-24);
  CGSize measured=[collectionText sizeThatFits:CGSizeMake(width,CGFLOAT_MAX)];
  collectionText.frame=CGRectMake(12,8,width,measured.height);
  collectionScroll.contentSize=CGSizeMake(collectionScroll.bounds.size.width,measured.height+16);
  collectionScroll.contentOffset=CGPointZero;
}
- (NSString *)codexText {
  NSMutableString *text=[NSMutableString string];
  NSArray *entries=content[@"crabs"];
  for (NSUInteger i=0;i<entries.count && i<32;i++) {
    NSDictionary *entry=entries[i];uint32_t mask=1u<<(unsigned)i;
    BOOL seen=(game.seenCrabs&mask)!=0,caught=(game.caughtCards&mask)!=0;
    NSString *name=seen||caught?[self localized:entry[@"name"]]:[self text:@"locked"];
    NSString *state=caught?[self text:@"codexCaught"]:seen?[self text:@"codexSeen"]:[self text:@"locked"];
    [text appendFormat:@"%@  ·  %@\n",name,state];
  }
  return text;
}
- (NSString *)achievementText {
  NSMutableString *text=[NSMutableString string];
  NSArray *entries=content[@"awards"];
  for (NSUInteger i=0;i<entries.count && i<32;i++) {
    NSDictionary *entry=entries[i];BOOL unlocked=(game.unlocked&(1u<<(unsigned)i))!=0;
    NSString *name=unlocked?[self localized:entry[@"name"]]:[self text:@"locked"];
    NSString *description=unlocked?[self localized:entry[@"desc"]]:@"";
    [text appendFormat:@"%@%@%@\n",name,description.length?@"  ·  ":@"",description];
  }
  return text;
}
- (NSString *)languageName {
  NSArray *names=@[@"简体中文",@"繁體中文",@"English"];
  return names[MIN(game.language,2)];
}
- (NSArray<NSDictionary *> *)originalItems {
  if (originalSection==2) return [originalCatalog[@"scenes"] isKindOfClass:NSArray.class]?originalCatalog[@"scenes"]:@[];
  NSDictionary *source=nil;
  if (originalSection==0) source=originalCatalog[@"cards"];
  else if (originalSection==1) source=originalCatalog[@"crabs"];
  else if (originalSection==3) source=originalCatalog[@"achievements"];
  else if (originalSection==4) source=originalCatalog[@"flags"][@"brushes"];
  if (![source isKindOfClass:NSDictionary.class]) return @[];
  NSArray *keys=[[source allKeys] sortedArrayUsingSelector:@selector(compare:)];
  NSMutableArray *items=[NSMutableArray arrayWithCapacity:keys.count];
  for (NSString *key in keys) {
    NSDictionary *value=source[key];
    [items addObject:originalSection==4?@{@"id":key,@"occurrences":value[@"occurrences"] ?: @[]}:value];
  }
  return items;
}
- (NSUInteger)originalPageSize { return originalSection==0?12:originalSection==2?8:20; }
- (NSString *)originalSectionName {
  NSArray *names=@[@"原版 335 张卡牌",@"原版 140 只螃蟹",@"原版 129 个场景",@"原版 17 项成就",@"原版 4 面旗帜",@"Rattle 样例图鉴"];
  return names[MIN((NSUInteger)MAX(originalSection,0),names.count-1)];
}
- (NSString *)originalItemText:(NSDictionary *)item {
  NSString *identifier=[item[@"id"] isKindOfClass:NSString.class]?item[@"id"]:@"";
  if (originalSection==0) return [NSString stringWithFormat:@"%@ · %@ · %@ 能\n%@\n\n",item[@"name"] ?: identifier,item[@"rarity"] ?: @"",item[@"cost"] ?: @"?",item[@"text"] ?: @""];
  if (originalSection==1) {
    NSArray *trait=item[@"trait"];
    NSString *detail=[trait isKindOfClass:NSArray.class]?[trait componentsJoinedByString:@" · "]:item[@"dead"] ?: @"";
    return [NSString stringWithFormat:@"%@ · %@\n%@\n\n",item[@"name"] ?: item[@"displayName"] ?: identifier,identifier,detail];
  }
  if (originalSection==2) return [NSString stringWithFormat:@"%@ · %@ · %lu 句台词 · %lu 个角色\n\n",identifier,item[@"path"] ?: @"",(unsigned long)[item[@"lines"] count],(unsigned long)[item[@"cast"] count]];
  if (originalSection==3) return [NSString stringWithFormat:@"%@ · %@\n%@\n\n",item[@"name"] ?: identifier,identifier,item[@"desc"] ?: @""];
  return [NSString stringWithFormat:@"%@ · %@\n\n",identifier,[item description]];
}
- (NSUInteger)originalPageCount {
  NSUInteger pageSize=[self originalPageSize],count=[self originalItems].count;
  return MAX(1,(count+pageSize-1)/pageSize);
}
- (NSString *)originalPageText {
  NSArray *items=[self originalItems];NSUInteger pageSize=[self originalPageSize];
  NSUInteger pages=[self originalPageCount];originalPage=MIN(originalPage,pages-1);
  NSUInteger first=originalPage*pageSize,last=MIN(items.count,first+pageSize);
  NSMutableString *text=[NSMutableString stringWithFormat:@"%@ · %lu / %lu\n单敌原版战斗已接入白名单效果；未适配牌会显示原因并禁用。\n\n",[self originalSectionName],(unsigned long)originalPage+1,(unsigned long)pages];
  for (NSUInteger i=first;i<last;i++) [text appendString:[self originalItemText:items[i]]];
  return text;
}
- (NSDictionary *)originalCard:(NSString *)identifier {
  NSDictionary *cards=originalCatalog[@"cards"];
  NSDictionary *card=cards[identifier];
  return [card isKindOfClass:NSDictionary.class]?card:@{};
}
- (NSArray<NSString *> *)originalBattleDeck {
  return @[@"asm",@"cargo_run",@"borrowck",@"dk_bun",@"coffee",@"clippy",@"op_cut",@"baozi",@"dk_unplug",@"op_focus",@"op_share",@"matching",@"contrib",@"p_suite",@"fc_audit",@"st_halving",@"fork_star",@"dk_crowbar",@"dk_candle",@"dk_reboot"];
}
- (void)startOriginalBattle {
  originalRuntime=[[OriginalCardRuntime alloc] initWithPlayerHP:80 enemyHP:120 energy:3];
  [originalRuntime resetWithCardIDs:[self originalBattleDeck]];
  originalBattle=YES;
  game.screen=RattleBattle;
}
- (void)renderOriginalBattle {
  titleLine.text=@"原版卡牌战斗";
  statusLine.text=[NSString stringWithFormat:@"我方 %ld/%ld  ·  敌方 %ld  ·  格挡 %ld  ·  能量 %ld",(long)originalRuntime.playerHP,(long)80,(long)originalRuntime.enemyHP,(long)originalRuntime.playerBlock,(long)originalRuntime.energy];
  storyLine.text=originalError.length?originalError:@"原版 play 函数正在 JavaScriptCore 原生进程中执行";
  [self loadImageNamed:@"react"];
  foe.hidden=NO;
  NSArray<NSString *> *hand=[originalRuntime handCardIDs];
  for (NSUInteger i=0;i<hand.count && i<5;i++) {
    NSDictionary *card=[self originalCard:hand[i]];
    NSInteger cost=[card[@"cost"] integerValue];
    NSString *name=card[@"name"] ?: hand[i];
    NSString *text=card[@"text"] ?: @"";
    NSString *reason=nil;
    BOOL supported=[originalRuntime supportsPlayFunction:card[@"play"] reason:&reason];
    NSString *subtitle=supported?[NSString stringWithFormat:@"%ld 能 · %@",(long)cost,text]:[NSString stringWithFormat:@"效果暂不支持 · %@",reason ?: @""];
    [self setAction:i title:name subtitle:subtitle enabled:supported && cost<=originalRuntime.energy color:supported?UIColor.systemOrangeColor:UIColor.systemGrayColor];
  }
  [self setAction:5 title:@"结束回合" subtitle:@"敌人攻击 8" enabled:YES color:UIColor.systemRedColor];
}
- (void)showOriginalHome {
  if (displayedOriginalHome) return;
  displayedOriginalHome=YES;
  if (!homeChrome) {
    homeChrome=[[NativeHomeChrome alloc] initWithFrame:self.view.bounds];
    homeChrome.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    __weak typeof(self) weakSelf=self;
    homeChrome.onAction=^(NSUInteger action){ [weakSelf handleOriginalHomeAction:action]; };
    homeChrome.onClose=^{ __strong typeof(weakSelf) strongSelf=weakSelf;if (!strongSelf) return;dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.12*NSEC_PER_SEC)),dispatch_get_main_queue(),^{[strongSelf->homeChrome showToastMessage:@"浏览器不让网页关掉自己，请直接关标签页"];}); };
    homeChrome.onCarouselSelect=^(NSString *identifier){ (void)identifier; };
    [homeChrome setCodexProgress:1 total:52];
    [self.view addSubview:homeChrome];
  }
  homeChrome.hidden=NO;
  [self.view bringSubviewToFront:homeChrome];
}
- (void)hideOriginalHome {
  displayedOriginalHome=NO;
  homeChrome.hidden=YES;
}
- (void)showNativeParityNotice:(NSString *)message {
  UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"原版逐项移植中" message:message preferredStyle:UIAlertControllerStyleAlert];
  [alert addAction:[UIAlertAction actionWithTitle:@"返回原版首页" style:UIAlertActionStyleDefault handler:nil]];
  [self presentViewController:alert animated:YES completion:nil];
}
- (void)handleOriginalHomeAction:(NSUInteger)action {
  if (action==3) { [self showOriginalCodex];return; }
  NSArray<NSString *> *names=@[@"新的冒险",@"多人游戏",@"账号",@"螃蟹图鉴",@"预载游戏",@"设置"];
  if (action>=names.count) return;
  NSString *message=action==0?@"原版 2.6 的关卡、场景动作和全流程尚未逐项移植；为避免启动与原版不同的缩小版，本入口暂不跳转。":action==1?@"原版多人房间、同步和网络协议尚未完成原生移植。":action==2?@"原版账号与登录流程尚未完成原生移植。":action==4?@"原版资源预载与227.8 MB资源进度尚未完成逐包对齐。":@"原版设置面板和所有选项尚未逐项对齐。";
  [self showNativeParityNotice:message];
}
- (void)showOriginalCodex {
  if (codexView) return;
  NSURL *url=[NSBundle.mainBundle URLForResource:@"title-crabs" withExtension:@"json"];
  NSData *data=url?[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil]:nil;
  NSDictionary *root=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
  NSArray *entries=root[@"entries"];
  if (![entries isKindOfClass:NSArray.class] || entries.count!=52) {
    [self showNativeParityNotice:@"线上原版52项图鉴数据缺失，停止显示不完整内容。"];
    return;
  }
  codexView=[[NativeCodexView alloc] initWithEntries:entries seenIdentifiers:[NSSet setWithObject:@"ferris"]];
  codexView.frame=self.view.bounds;
  codexView.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
  __weak typeof(self) weakSelf=self;
  codexView.onClose=^{ __strong typeof(weakSelf) strongSelf=weakSelf;if (!strongSelf) return;[strongSelf->codexView removeFromSuperview];strongSelf->codexView=nil; };
  [self.view addSubview:codexView];
}
- (void)render {
  if (game.screen==RattleTitle) { [self showOriginalHome];return; }
  [self hideOriginalHome];
  [self loadImageNamed:nil];
  speakerLine.hidden=YES;hero.hidden=NO;foe.hidden=YES;nativeStage.hidden=YES;storyPanel.hidden=NO;collectionScroll.hidden=YES;noteLine.text=@"";
  [self hideActionsFrom:0];
  UIColor *primary=UIColor.systemMintColor,*secondary=UIColor.systemIndigoColor;
  if (game.screen==RattleTitle) {
    titleLine.text=[self text:@"title"];statusLine.text=[self text:@"studio"];
    storyLine.text=[NSString stringWithFormat:@"%@\n%@",[self text:@"newsLocked"],[self text:@"newsLockedDesc"]];
    [self setAction:0 title:[self text:@"begin"] subtitle:nil enabled:YES color:primary];
    [self setAction:1 title:[self text:@"resume"] subtitle:nil enabled:hasSaved color:secondary];
    [self setAction:2 title:[self text:@"codex"] subtitle:nil enabled:YES color:UIColor.systemTealColor];
    [self setAction:3 title:[self text:@"achievements"] subtitle:nil enabled:YES color:UIColor.systemPurpleColor];
    [self setAction:4 title:[self text:@"settings"] subtitle:nil enabled:YES color:UIColor.systemBlueColor];
    [self setAction:5 title:[self text:@"online"] subtitle:nil enabled:YES color:UIColor.systemOrangeColor];
  } else if (game.screen==RattleMode) {
    titleLine.text=[self text:@"modeAsk"];statusLine.text=[self text:@"difficulty"];
    storyLine.text=[NSString stringWithFormat:@"%@\n%@",[self text:@"devDesc"],[self text:@"prodDesc"]];
    [self setAction:0 title:[self text:@"dev"] subtitle:nil enabled:YES color:UIColor.systemTealColor];
    [self setAction:1 title:[self text:@"prod"] subtitle:nil enabled:YES color:UIColor.systemBlueColor];
    [self setAction:2 title:@"原版卡牌效果" subtitle:@"JavaScriptCore 原生执行" enabled:YES color:UIColor.systemOrangeColor];
  } else if (game.screen==RattleStory) {
    const RattleSceneSpec *sceneInfo=rattle_scene(game.scene);
    NSDictionary *scene=content[@"scenes"][game.scene];NSArray *lines=scene[@"lines"];
    NSDictionary *line=game.line<lines.count?lines[game.line]:@{};NSString *speaker=line[@"who"] ?: @"";
    titleLine.text=[self localized:scene[@"title"]];
    statusLine.text=[NSString stringWithFormat:@"%lu / %lu · %u / %u",(unsigned long)game.scene+1,(unsigned long)rattle_scene_count(),(unsigned)game.line+1,(unsigned)sceneInfo->lineCount];
    speakerLine.text=[self speakerName:speaker];speakerLine.hidden=!speaker.length;storyLine.text=[self localized:line];
    if (game.scene==0) {
      nativeStage.hidden=NO;
      hero.hidden=YES;
      [nativeStage setCharacter:[self localImage:@"ferris"]];
    } else if (assets[speaker]) [self loadImageNamed:speaker];
    [self setAction:0 title:[self text:@"tips"] subtitle:nil enabled:YES color:primary];
  } else if (game.screen==RattleBattle && originalBattle) {
    [self renderOriginalBattle];
  } else if (game.screen==RattleBattle) {
    const RattleEnemySpec *enemyInfo=rattle_enemy(game.fight.enemy);NSDictionary *enemy=content[@"enemies"][game.fight.enemy];
    titleLine.text=[self localized:enemy[@"name"]];
    statusLine.text=[NSString stringWithFormat:@"%@ %u/%u  ·  %@ %u  ·  %@ %u  ·  %@ %u",[self text:@"you"],(unsigned)game.fight.battle.hp,(unsigned)game.maxHp,[self text:@"enemy"],(unsigned)game.fight.battle.enemy,[self text:@"block"],(unsigned)game.fight.battle.shield,[self text:@"energy"],(unsigned)game.fight.battle.energy];
    RattleMove move=enemyInfo->moves[game.fight.turn%enemyInfo->moveCount];NSString *intent=[self text:@"intentWait"];
    if (move.attack && move.block) intent=[[[self text:@"intentBoth"] stringByReplacingOccurrencesOfString:@"{a}" withString:@(move.attack).stringValue] stringByReplacingOccurrencesOfString:@"{b}" withString:@(move.block).stringValue];
    else if (move.attack) intent=[[self text:@"intentAttack"] stringByReplacingOccurrencesOfString:@"{a}" withString:@(move.attack).stringValue];
    else if (move.block) intent=[[self text:@"intentBlock"] stringByReplacingOccurrencesOfString:@"{b}" withString:@(move.block).stringValue];
    storyLine.text=intent;[self loadImageNamed:[NSString stringWithUTF8String:enemyInfo->id]];foe.hidden=NO;
    for (NSUInteger i=0;i<game.fight.handCount && i<5;i++) {
      NSUInteger cardIndex=game.fight.hand[i];const RattleCardSpec *card=rattle_card(cardIndex);
      [self setAction:i title:[self cardName:cardIndex] subtitle:[self cardSubtitle:cardIndex] enabled:card->cost<=game.fight.battle.energy color:card->damage?UIColor.systemOrangeColor:UIColor.systemIndigoColor];
    }
    [self setAction:5 title:[self text:@"endTurn"] subtitle:nil enabled:YES color:UIColor.systemRedColor];
  } else if (game.screen==RattleReward) {
    titleLine.text=[self text:@"win"];statusLine.text=[NSString stringWithFormat:@"%@ %u  ·  %@ %u",[self text:@"hp"],(unsigned)game.hp,[self text:@"coins"],(unsigned)game.coins];
    storyLine.text=[self text:@"pickedCard"];
    for (NSUInteger i=0;i<game.rewardCount && i<3;i++) [self setAction:i title:[self cardName:game.reward[i]] subtitle:[self cardSubtitle:game.reward[i]] enabled:YES color:UIColor.systemPurpleColor];
  } else if (game.screen==RattleCodex || game.screen==RattleAchievements) {
    BOOL codex=game.screen==RattleCodex;
    titleLine.text=[self text:codex?@"codex":@"achievements"];
    statusLine.text=codex?[NSString stringWithFormat:@"%@  ·  %@ %u",[self originalSectionName],[self text:@"codexSeen"],__builtin_popcount(game.seenCrabs)]:@"";
    storyPanel.hidden=YES;collectionScroll.hidden=NO;hero.hidden=YES;
    [self showCollection:codex?(originalSection==5?[self codexText]:[self originalPageText]):[self achievementText]];
    [self setAction:0 title:[self text:@"back"] subtitle:nil enabled:YES color:secondary];
    if (codex) {
      if (originalSection<5) {
        [self setAction:1 title:@"上一页" subtitle:nil enabled:originalPage>0 color:UIColor.systemTealColor];
        [self setAction:2 title:@"下一页" subtitle:nil enabled:originalPage+1<[self originalPageCount] color:UIColor.systemBlueColor];
      } else [self setAction:1 title:@"" subtitle:nil enabled:NO color:UIColor.clearColor];
      if (originalSection==5) [self setAction:2 title:@"" subtitle:nil enabled:NO color:UIColor.clearColor];
      [self setAction:3 title:@"切换内容目录" subtitle:nil enabled:YES color:UIColor.systemPurpleColor];
    }
  } else if (game.screen==RattleSettings) {
    titleLine.text=[self text:@"settings"];statusLine.text=[NSString stringWithFormat:@"%@ · %@ · %@",[self languageName],game.streamer?[self text:@"streamerOn"]:[self text:@"streamerOff"],game.difficulty?[self text:@"prod"]:[self text:@"dev"]];
    storyLine.text=[self text:@"streamerHint"];
    [self setAction:0 title:[self text:@"language"] subtitle:[self languageName] enabled:YES color:primary];
    [self setAction:1 title:[self text:@"streamer"] subtitle:nil enabled:YES color:secondary];
    [self setAction:2 title:[self text:@"difficulty"] subtitle:nil enabled:YES color:UIColor.systemTealColor];
    [self setAction:3 title:[self text:@"back"] subtitle:nil enabled:YES color:UIColor.systemBlueColor];
  } else if (game.screen==RattleOnline) {
    titleLine.text=[self text:@"online"];statusLine.text=[self text:@"offline"];
    storyLine.text=@"原生在线账号、房间和云存档接入尚未移植。当前战役和进度均在本机运行与保存。";
    [self setAction:0 title:[self text:@"back"] subtitle:nil enabled:YES color:secondary];
  } else if (game.screen==RattleGameOver && originalBattle) {
    titleLine.text=@"原版战斗失败";statusLine.text=[NSString stringWithFormat:@"我方生命 %ld",(long)originalRuntime.playerHP];storyLine.text=@"原版卡牌战斗已结束";
    [self setAction:0 title:@"重新开始" subtitle:nil enabled:YES color:primary];[self setAction:1 title:@"返回标题" subtitle:nil enabled:YES color:secondary];
  } else if (game.screen==RattleVictory && originalBattle) {
    titleLine.text=@"原版战斗胜利";statusLine.text=[NSString stringWithFormat:@"剩余生命 %ld",(long)originalRuntime.playerHP];storyLine.text=@"JavaScriptCore 原生效果执行完成";
    [self setAction:0 title:@"再战一次" subtitle:nil enabled:YES color:primary];[self setAction:1 title:@"返回标题" subtitle:nil enabled:YES color:secondary];
  } else if (game.screen==RattleGameOver) {
    titleLine.text=[self text:@"gameover"];statusLine.text=[NSString stringWithFormat:@"%@ %u",[self text:@"hp"],(unsigned)game.hp];storyLine.text=[self text:@"lose"];
    [self setAction:0 title:[self text:@"begin"] subtitle:nil enabled:YES color:primary];
    [self setAction:1 title:[self text:@"back"] subtitle:nil enabled:YES color:secondary];
  } else {
    titleLine.text=[self text:@"victory"];statusLine.text=[NSString stringWithFormat:@"%@ %u  ·  %@ %u",[self text:@"coins"],(unsigned)game.coins,[self text:@"wins"],(unsigned)game.wins];storyLine.text=[self text:@"ending"];
    [self setAction:0 title:[self text:@"begin"] subtitle:nil enabled:YES color:primary];
    [self setAction:1 title:[self text:@"back"] subtitle:nil enabled:YES color:secondary];
  }
  [self.view setNeedsLayout];
}
- (void)performOriginalBattleAction:(NSUInteger)index {
  originalError=nil;
  if (index==5) {
    [originalRuntime enemyHit:8];
    if (originalRuntime.playerHP<=0) game.screen=RattleGameOver;
    else [originalRuntime endTurn];
    return;
  }
  NSArray<NSString *> *hand=[originalRuntime handCardIDs];
  if (index>=hand.count) return;
  NSString *identifier=hand[index];
  NSDictionary *card=[self originalCard:identifier];
  NSString *reason=nil;
  BOOL played=[originalRuntime playCardSource:card[@"play"] numbers:card[@"numbers"] cardID:identifier cost:[card[@"cost"] integerValue] reason:&reason];
  if (!played) { originalError=reason ?: @"卡牌效果未执行";return; }
  if (originalRuntime.enemyHP<=0) game.screen=RattleVictory;
  else if (originalRuntime.playerHP<=0) game.screen=RattleGameOver;
}
- (void)performAction:(UIButton *)sender {
  NSUInteger index=(NSUInteger)sender.tag;
  RattleScreen before=(RattleScreen)game.screen;
  uint8_t previousScene=game.scene,previousLine=game.line;
  UIImageView *actor=before==RattleBattle && index==5?foe:hero;
  [UIView animateWithDuration:.1 animations:^{ actor.transform=CGAffineTransformMakeTranslation(before==RattleBattle && index==5?-14:14,-4); } completion:^(BOOL finished){
    (void)finished;
    [UIView animateWithDuration:.16 animations:^{ actor.transform=CGAffineTransformIdentity; }];
  }];
  if (before==RattleTitle) {
    if (index==0) game.screen=RattleMode;
    else if (index==1 && hasSaved) { game=savedGame;hasSaved=NO;[self setLanguage:game.language]; }
    else if (index==2) game.screen=RattleCodex;
    else if (index==3) game.screen=RattleAchievements;
    else if (index==4) game.screen=RattleSettings;
    else if (index==5) game.screen=RattleOnline;
  } else if (before==RattleMode) {
    if (index==2) [self startOriginalBattle];
    else { originalBattle=NO;originalError=nil;rattle_new_game(&game,index==0?0:1); }
  } else if (before==RattleStory) {
    rattle_advance(&game);
    if (previousScene==0) {
      if (previousLine==0) [nativeStage playIntroAction:@"print"];
      else if (previousLine==2) [nativeStage playIntroAction:@"raise"];
      else if (previousLine==3) [nativeStage playIntroAction:@"rush"];
      else if (previousLine==8) [nativeStage playIntroAction:@"carry"];
    }
  } else if (before==RattleBattle) {
    if (originalBattle) [self performOriginalBattleAction:index];
    else if (index<5) rattle_play(&game,(uint8_t)index);
    else if (index==5) rattle_end_turn(&game);
  } else if (before==RattleReward) rattle_choose_reward(&game,(uint8_t)index);
  else if (before==RattleSettings) {
    if (index==0) [self setLanguage:(uint8_t)((game.language+1)%3)];
    else if (index==1) game.streamer^=1;
    else if (index==2) game.difficulty^=1;
    else if (index==3) game.screen=RattleTitle;
  } else if (before==RattleCodex) {
    if (index==0) game.screen=RattleTitle;
    else if (index==1 && originalSection<5) originalPage=originalPage?originalPage-1:0;
    else if (index==2 && originalSection<5) {
      NSUInteger pageSize=[self originalPageSize];
      NSUInteger count=[self originalItems].count;
      NSUInteger pages=MAX(1,(count+pageSize-1)/pageSize);
      originalPage=MIN(originalPage+1,pages-1);
    } else if (index==3) { originalSection=(originalSection+1)%6;originalPage=0; }
  } else if (before==RattleAchievements || before==RattleOnline) game.screen=RattleTitle;
  else if (before==RattleGameOver || before==RattleVictory) {
    if (originalBattle) {
      if (index==0) [self startOriginalBattle];
      else { originalBattle=NO;originalRuntime=nil;originalError=nil;rattle_init(&game); }
    } else if (index==0) game.screen=RattleMode;
    else rattle_init(&game);
  }
  [self saveGame];
  [self render];
}
@end

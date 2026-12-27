#import "NativeHomeChrome.h"
#import <CoreText/CoreText.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>

@interface NativeCrabActor:NSObject
@property(nonatomic,strong) UIImageView *imageView;
@property(nonatomic,strong) UILabel *bubble;
@property(nonatomic,copy) NSString *identifier;
@property(nonatomic,copy) NSString *name;
@property(nonatomic,copy) NSString *quote;
@property(nonatomic) CGFloat x;
@property(nonatomic) CGFloat y;
@property(nonatomic) CGFloat velocity;
@property(nonatomic) CGFloat verticalVelocity;
@property(nonatomic) CGFloat rest;
@property(nonatomic) CGFloat talk;
@property(nonatomic) CGFloat phase;
@end
@implementation NativeCrabActor
@end

@interface NativeHomeChrome ()
@property(nonatomic,strong) UIView *canvas;
@property(nonatomic,strong) UIView *popup;
@property(nonatomic,strong) UIView *toast;
@property(nonatomic,strong) CADisplayLink *displayLink;
@property(nonatomic,strong) NSMutableArray<NativeCrabActor *> *actors;
@property(nonatomic,strong) NSMutableArray<UIButton *> *menuButtons;
@property(nonatomic,strong) UILabel *progressLabel;
@property(nonatomic,strong) UILabel *onlineLabel;
@property(nonatomic,strong) UILabel *toastHeadline;
@property(nonatomic,strong) UILabel *selectedLabel;
@property(nonatomic) NSUInteger selectedAction;
@property(nonatomic) NSUInteger seenCount;
@property(nonatomic) NSUInteger onlineCount;
@property(nonatomic) CFTimeInterval lastFrame;
@property(nonatomic) BOOL active;
@property(nonatomic) BOOL popupVisible;
@property(nonatomic) BOOL toastVisible;
@property(nonatomic) CGFloat scaleValue;
@end

@implementation NativeHomeChrome

- (instancetype)initWithFrame:(CGRect)frame {
  self=[super initWithFrame:frame];
  if (!self) return nil;
  _seenCount=1;
  _onlineCount=47;
  _scaleValue=1;
  self.backgroundColor=[UIColor colorWithRed:247.0/255 green:248.0/255 blue:250.0/255 alpha:1];
  [self registerTitleFonts];
  [self buildCanvas];
  return self;
}

- (void)registerTitleFonts {
  for (NSString *name in @[@"SmileySans",@"Inter"]) {
    NSURL *url=[NSBundle.mainBundle URLForResource:name withExtension:@"ttf"];
    if (url) CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url,kCTFontManagerScopeProcess,NULL);
  }
}

- (UIFont *)inter:(CGFloat)size weight:(CGFloat)weight {
  UIFont *base=[UIFont fontWithName:@"Inter-Regular" size:size] ?: [UIFont systemFontOfSize:size weight:weight];
  UIFontDescriptor *descriptor=[base.fontDescriptor fontDescriptorByAddingAttributes:@{UIFontDescriptorTraitsAttribute:@{UIFontWeightTrait:@(weight)}}];
  return [UIFont fontWithDescriptor:descriptor size:size] ?: base;
}

- (UIFont *)smiley:(CGFloat)size {
  return [UIFont fontWithName:@"SmileySans-Oblique" size:size] ?: [UIFont systemFontOfSize:size weight:UIFontWeightRegular];
}

- (UILabel *)label:(NSString *)text frame:(CGRect)frame font:(UIFont *)font color:(UIColor *)color alignment:(NSTextAlignment)alignment {
  UILabel *label=[UILabel new];
  label.frame=frame;
  label.text=text;
  label.font=font;
  label.textColor=color;
  label.textAlignment=alignment;
  label.adjustsFontSizeToFitWidth=NO;
  label.numberOfLines=1;
  return label;
}

- (UIImage *)image:(NSString *)name extension:(NSString *)extension {
  NSString *path=[NSBundle.mainBundle pathForResource:name ofType:extension];
  if (!path) return nil;
  CGImageSourceRef source=CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:path],NULL);
  if (!source) return nil;
  NSDictionary *options=@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,(__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@512,(__bridge NSString *)kCGImageSourceShouldCache:@NO};
  CGImageRef cg=CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)options);
  CFRelease(source);
  if (!cg) return nil;
  UIImage *image=[UIImage imageWithCGImage:cg scale:3 orientation:UIImageOrientationUp];
  CGImageRelease(cg);
  return image;
}

- (UIView *)rect:(CGRect)frame color:(UIColor *)color {
  UIView *view=[[UIView alloc] initWithFrame:frame];
  view.backgroundColor=color;
  view.userInteractionEnabled=NO;
  [self.canvas addSubview:view];
  return view;
}

- (UIButton *)iconButton:(NSString *)name frame:(CGRect)frame accessibility:(NSString *)accessibility action:(SEL)action {
  UIButton *button=[UIButton buttonWithType:UIButtonTypeCustom];
  button.frame=frame;
  button.accessibilityLabel=accessibility;
  UIImageView *image=[[UIImageView alloc] initWithImage:[self image:name extension:@"png"]];
  image.contentMode=UIViewContentModeScaleAspectFit;
  image.frame=CGRectInset(button.bounds,5.5,5.5);
  image.userInteractionEnabled=NO;
  [button addSubview:image];
  if (action) [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
  [self.canvas addSubview:button];
  return button;
}

- (void)buildCanvas {
  _canvas=[[UIView alloc] initWithFrame:CGRectMake(0,0,1366,768)];
  _canvas.backgroundColor=UIColor.clearColor;
  _canvas.clipsToBounds=YES;
  [self addSubview:_canvas];
  UIColor *shell=[UIColor colorWithRed:247.0/255 green:248.0/255 blue:250.0/255 alpha:1];
  UIColor *muted=[UIColor colorWithRed:90.0/255 green:93.0/255 blue:107.0/255 alpha:1];
  [self rect:CGRectMake(0,0,1366,768) color:shell];
  [self rect:CGRectMake(54.84,54.84,1256.31,677.5) color:UIColor.whiteColor];
  [self rect:CGRectMake(0,54.84,54.84,677.5) color:shell];
  [self rect:CGRectMake(1311.16,54.84,54.84,677.5) color:shell];
  UIView *footer=[self rect:CGRectMake(0,732.34,1366,35.66) color:shell];
  footer.layer.borderColor=[UIColor colorWithRed:230.0/255 green:232.0/255 blue:237.0/255 alpha:1].CGColor;
  footer.layer.borderWidth=.6;
  UIView *header=[self rect:CGRectMake(0,0,1366,54.84) color:shell];
  CAGradientLayer *gradient=[CAGradientLayer layer];
  gradient.frame=header.bounds;
  gradient.startPoint=CGPointMake(0,0.5);
  gradient.endPoint=CGPointMake(1,0.5);
  gradient.colors=@[(id)[UIColor colorWithRed:251.0/255 green:227.0/255 blue:210.0/255 alpha:1].CGColor,(id)shell.CGColor];
  gradient.locations=@[@0,@0.31];
  [header.layer insertSublayer:gradient atIndex:0];
  [self rect:CGRectMake(0,54.4,1366,.55) color:[UIColor colorWithRed:231.0/255 green:233.0/255 blue:238.0/255 alpha:1]];
  UIImageView *brand=[[UIImageView alloc] initWithImage:[self image:@"app" extension:@"png"]];
  brand.frame=CGRectMake(13.7,13.05,27.42,27.42);
  brand.contentMode=UIViewContentModeScaleAspectFit;
  [_canvas addSubview:brand];
  [self iconButton:@"menu" frame:CGRectMake(52.08,6.19,41.14,41.14) accessibility:@"主菜单" action:@selector(togglePopup)];
  [_canvas addSubview:[self label:@"crab-adventure" frame:CGRectMake(101.44,13.39,151,26.74) font:[self inter:13 weight:UIFontWeightSemibold] color:UIColor.blackColor alignment:NSTextAlignmentLeft]];
  _selectedLabel=[self label:@"" frame:CGRectZero font:[self inter:12 weight:UIFontWeightRegular] color:muted alignment:NSTextAlignmentCenter];
  [self iconButton:@"run" frame:CGRectMake(1069.86,6.19,41.14,41.14) accessibility:@"开始当前项目" action:@selector(runSelected)];
  [self iconButton:@"search" frame:CGRectMake(1146.63,6.19,41.14,41.14) accessibility:@"螃蟹图鉴" action:@selector(openCodex)];
  [self iconButton:@"settings" frame:CGRectMake(1195.98,6.19,41.14,41.14) accessibility:@"设置" action:@selector(openSettings)];
  UIButton *min=[UIButton buttonWithType:UIButtonTypeCustom];min.frame=CGRectMake(1256.31,0,54.84,53.52);min.accessibilityLabel=@"最小化";[min addTarget:self action:@selector(minimize) forControlEvents:UIControlEventTouchUpInside];
  UIImageView *minIcon=[[UIImageView alloc] initWithImage:[self image:@"min" extension:@"png"]];minIcon.frame=CGRectMake(16,25.2,22,3);minIcon.contentMode=UIViewContentModeScaleAspectFit;[min addSubview:minIcon];[_canvas addSubview:min];
  UIButton *close=[UIButton buttonWithType:UIButtonTypeCustom];close.frame=CGRectMake(1311.16,0,54.84,53.52);close.accessibilityLabel=@"关闭";[close addTarget:self action:@selector(closeRequested) forControlEvents:UIControlEventTouchUpInside];
  UIImageView *closeIcon=[[UIImageView alloc] initWithImage:[self image:@"x" extension:@"png"]];closeIcon.frame=CGRectMake(16,16,22,22);closeIcon.contentMode=UIViewContentModeScaleAspectFit;[close addSubview:closeIcon];[_canvas addSubview:close];
  [self iconButton:@"project" frame:CGRectMake(6.19,63.06,41.14,41.14) accessibility:@"项目" action:@selector(beginAdventure)];
  [self iconButton:@"todowin" frame:CGRectMake(6.19,682.98,41.14,41.14) accessibility:@"TODO" action:@selector(showTodo)];
  UIButton *news=[self iconButton:@"news" frame:CGRectMake(1318.67,63.06,41.14,41.14) accessibility:@"通知" action:@selector(toggleToast)];
  UIView *notificationDot=[[UIView alloc] initWithFrame:CGRectMake(31,6,8,8)];
  notificationDot.backgroundColor=[UIColor colorWithRed:218.0/255 green:45.0/255 blue:62.0/255 alpha:1];
  notificationDot.layer.cornerRadius=4;
  [news addSubview:notificationDot];
  [self buildTitleMenu];
  [self buildFooter];
  [self buildToast];
  [self buildCarousel];
}

- (void)buildTitleMenu {
  UIColor *muted=[UIColor colorWithRed:90.0/255 green:93.0/255 blue:107.0/255 alpha:1];
  UIColor *blue=[UIColor colorWithRed:49.0/255 green:95.0/255 blue:189.0/255 alpha:1];
  [_canvas addSubview:[self label:@"钓蟹大冒险" frame:CGRectMake(484.14,94.81,397.72,87.49) font:[self inter:58 weight:UIFontWeightBold] color:UIColor.blackColor alignment:NSTextAlignmentCenter]];
  NSArray<NSString *> *names=@[@"新的冒险",@"多人游戏",@"账号",@"螃蟹图鉴",@"预载游戏",@"设置"];
  _menuButtons=[NSMutableArray array];
  for (NSUInteger i=0;i<names.count;i++) {
    CGFloat y=201.48+65.8125*i;
    UIButton *button=[UIButton buttonWithType:UIButtonTypeCustom];
    button.frame=CGRectMake(484.14,y,397.72,65.8125);
    button.tag=(NSInteger)i;
    button.accessibilityLabel=names[i];
    [button addTarget:self action:@selector(selectMenu:) forControlEvents:UIControlEventTouchUpInside];
    [_canvas addSubview:button];
    [_menuButtons addObject:button];
    UILabel *title=[self label:names[i] frame:CGRectMake(0,13,156,40) font:[self inter:24 weight:UIFontWeightRegular] color:i==0?UIColor.blackColor:muted alignment:NSTextAlignmentLeft];
    title.userInteractionEnabled=NO;
    [button addSubview:title];
    if (i==3) {
      _progressLabel=[self label:@"1/52" frame:CGRectMake(156.33,13,90,40) font:[self inter:24 weight:UIFontWeightRegular] color:blue alignment:NSTextAlignmentLeft];
      _progressLabel.userInteractionEnabled=NO;
      [button addSubview:_progressLabel];
    }
    if (i==4) {
      UILabel *metadata=[self label:@"2.6 / 227.8 MB" frame:CGRectMake(156.33,9.59,235.4,46.63) font:[self inter:24 weight:UIFontWeightRegular] color:blue alignment:NSTextAlignmentLeft];
      metadata.userInteractionEnabled=NO;
      [button addSubview:metadata];
    }
  }
  UIImageView *selected=[[UIImageView alloc] initWithImage:[self image:@"run" extension:@"png"]];
  selected.frame=CGRectMake(434.78,219.31,30.16,30.16);
  selected.contentMode=UIViewContentModeScaleAspectFit;
  selected.tag=9001;
  [_canvas addSubview:selected];
}

- (void)buildFooter {
  UIColor *footer=[UIColor colorWithRed:73.0/255 green:75.0/255 blue:87.0/255 alpha:1];
  UIFont *font=[self inter:12 weight:UIFontWeightRegular];
  NSArray<NSDictionary *> *items=@[
    @{ @"text":@"由沈阳铜硼钾科技有限公司出品",@"frame":[NSValue valueWithCGRect:CGRectMake(19.19,738.5,230.41,24.67)] },
    @{ @"text":@"隐私政策",@"frame":[NSValue valueWithCGRect:CGRectMake(268.78,738.5,65.84,24.67)] },
    @{ @"text":@"服务条款",@"frame":[NSValue valueWithCGRect:CGRectMake(353.81,738.5,65.84,24.67)] },
    @{ @"text":@"QQ群交流：858714745",@"frame":[NSValue valueWithCGRect:CGRectMake(438.84,738.5,176.52,24.67)] }
  ];
  for (NSDictionary *item in items) [_canvas addSubview:[self label:item[@"text"] frame:[item[@"frame"] CGRectValue] font:font color:footer alignment:NSTextAlignmentLeft]];
  _onlineLabel=[self label:@"在线 47" frame:CGRectMake(1053.28,737.13,74.78,27.42) font:font color:footer alignment:NSTextAlignmentCenter];
  [_canvas addSubview:_onlineLabel];
  [_canvas addSubview:[self label:@"成就 0/61" frame:CGRectMake(1147.25,738.5,70.77,24.67) font:font color:footer alignment:NSTextAlignmentCenter]];
  UILabel *badge=[self label:@"非商业用途" frame:CGRectMake(1237.2,737.84,109.61,25.97) font:[self inter:12 weight:UIFontWeightRegular] color:[UIColor colorWithRed:32.0/255 green:138.0/255 blue:60.0/255 alpha:1] alignment:NSTextAlignmentCenter];
  badge.layer.cornerRadius=13;
  badge.layer.borderWidth=1.5;
  badge.layer.borderColor=badge.textColor.CGColor;
  badge.clipsToBounds=YES;
  [_canvas addSubview:badge];
}

- (void)buildToast {
  _toast=[[UIView alloc] initWithFrame:CGRectMake(910.69,617.95,384,97.94)];
  _toast.backgroundColor=UIColor.whiteColor;
  _toast.layer.cornerRadius=8;
  _toast.layer.borderWidth=1;
  _toast.layer.borderColor=[UIColor colorWithRed:201.0/255 green:204.0/255 blue:214.0/255 alpha:1].CGColor;
  _toast.layer.shadowColor=UIColor.blackColor.CGColor;
  _toast.layer.shadowOpacity=.2;
  _toast.layer.shadowRadius=10;
  _toast.layer.shadowOffset=CGSizeMake(0,6);
  UIImageView *info=[[UIImageView alloc] initWithImage:[self image:@"info" extension:@"png"]];
  info.frame=CGRectMake(17,13,28,28);info.contentMode=UIViewContentModeScaleAspectFit;[_toast addSubview:info];
  _toastHeadline=[self label:@"下载线路：海外" frame:CGRectMake(52,19,260,28) font:[self inter:16 weight:UIFontWeightSemibold] color:UIColor.blackColor alignment:NSTextAlignmentLeft];[_toast addSubview:_toastHeadline];
  UIButton *close=[UIButton buttonWithType:UIButtonTypeCustom];close.frame=CGRectMake(338.81,15.03,32.91,32.91);close.accessibilityLabel=@"关闭线路提示";[close addTarget:self action:@selector(dismissToast) forControlEvents:UIControlEventTouchUpInside];
  UIImageView *x=[[UIImageView alloc] initWithImage:[self image:@"x" extension:@"png"]];x.frame=CGRectInset(close.bounds,8,8);x.contentMode=UIViewContentModeScaleAspectFit;[close addSubview:x];[_toast addSubview:close];
  UIButton *change=[UIButton buttonWithType:UIButtonTypeCustom];change.frame=CGRectMake(53.42,53.43,35.67,26.73);change.accessibilityLabel=@"更改下载线路";[change setTitle:@"更改" forState:UIControlStateNormal];change.titleLabel.font=[self inter:16 weight:UIFontWeightRegular];[change setTitleColor:[UIColor colorWithRed:49.0/255 green:95.0/255 blue:189.0/255 alpha:1] forState:UIControlStateNormal];[change addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];[_toast addSubview:change];
  [_canvas addSubview:_toast];
  _toastVisible=YES;
}

- (void)buildCarousel {
  UIView *floor=[[UIView alloc] initWithFrame:CGRectMake(54.84,595.2,1256.31,137.14)];
  floor.backgroundColor=UIColor.clearColor;
  floor.clipsToBounds=YES;
  floor.tag=9002;
  [_canvas addSubview:floor];
  NSURL *url=[NSBundle.mainBundle URLForResource:@"title-crabs" withExtension:@"json"];
  NSData *data=url?[NSData dataWithContentsOfURL:url]:nil;
  NSDictionary *root=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
  NSArray<NSDictionary *> *entries=root[@"entries"];
  if (![entries isKindOfClass:NSArray.class]) return;
  NSMutableDictionary<NSString *,NSDictionary *> *byID=[NSMutableDictionary dictionary];
  for (NSDictionary *entry in entries) byID[entry[@"id"]]=entry;
  NSArray<NSString *> *candidates=@[@"bun",@"wasm",@"python",@"typescript",@"kotlin",@"ruby",@"swift"];
  NSMutableArray<NSString *> *shuffled=[candidates mutableCopy];
  for (NSUInteger i=shuffled.count;i>1;i--) { NSUInteger j=arc4random_uniform((uint32_t)i);[shuffled exchangeObjectAtIndex:i-1 withObjectAtIndex:j]; }
  NSMutableArray<NSString *> *chosen=[NSMutableArray arrayWithObject:@"ferris"];
  for (NSString *identifier in shuffled) if (chosen.count<7) [chosen addObject:identifier];
  for (NSUInteger i=chosen.count;i>1;i--) { NSUInteger j=arc4random_uniform((uint32_t)i);[chosen exchangeObjectAtIndex:i-1 withObjectAtIndex:j]; }
  _actors=[NSMutableArray array];
  CGFloat maxX=CGRectGetWidth(floor.bounds)-112;
  for (NSUInteger i=0;i<chosen.count;i++) {
    NSDictionary *entry=byID[chosen[i]];
    if (!entry) continue;
    NativeCrabActor *actor=[NativeCrabActor new];
    actor.identifier=chosen[i];actor.name=entry[@"name"];actor.quote=entry[@"quote"];
    actor.imageView=[[UIImageView alloc] initWithImage:[self image:entry[@"asset"] stringExtension:YES]];
    actor.imageView.frame=CGRectMake(0,0,153.59,128.91);
    actor.imageView.contentMode=UIViewContentModeScaleAspectFit;
    actor.imageView.layer.anchorPoint=CGPointMake(.5,1);
    actor.imageView.frame=CGRectMake(0,0,153.59,128.91);
    actor.imageView.userInteractionEnabled=NO;
    actor.bubble=[self label:actor.name frame:CGRectMake(0,-47.9,152,42.4) font:[self inter:14 weight:UIFontWeightRegular] color:UIColor.blackColor alignment:NSTextAlignmentCenter];
    actor.bubble.backgroundColor=UIColor.whiteColor;
    actor.bubble.layer.cornerRadius=6;
    actor.bubble.layer.borderWidth=1;
    actor.bubble.layer.borderColor=[UIColor colorWithRed:201.0/255 green:204.0/255 blue:214.0/255 alpha:1].CGColor;
    actor.bubble.hidden=YES;
    UIButton *hit=[UIButton buttonWithType:UIButtonTypeCustom];
    hit.frame=CGRectMake(0,0,153.59,128.91);hit.tag=(NSInteger)i;hit.accessibilityLabel=actor.name;
    [hit addTarget:self action:@selector(carouselTapped:) forControlEvents:UIControlEventTouchUpInside];
    [hit addSubview:actor.imageView];[hit addSubview:actor.bubble];
    [floor addSubview:hit];
    actor.x=maxX*((CGFloat)i+(.1+(CGFloat)arc4random_uniform(8000)/10000.0*.8))/(CGFloat)chosen.count;
    actor.velocity=(24+(CGFloat)arc4random_uniform(3600)/100.0)*(arc4random_uniform(2)?1:-1);
    actor.phase=(CGFloat)arc4random_uniform(628)/100.0;
    [_actors addObject:actor];
  }
}

- (UIImage *)image:(NSString *)name stringExtension:(BOOL)webp {
  if (![name isKindOfClass:NSString.class]) return nil;
  return [self image:[name stringByDeletingPathExtension] extension:webp?@"webp":[name pathExtension]];
}

- (void)layoutSubviews {
  [super layoutSubviews];
  CGFloat sx=CGRectGetWidth(self.bounds)/1366.0;
  CGFloat sy=CGRectGetHeight(self.bounds)/768.0;
  _scaleValue=MIN(sx,sy);
  _canvas.bounds=CGRectMake(0,0,1366,768);
  _canvas.center=CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
  _canvas.transform=CGAffineTransformMakeScale(_scaleValue,_scaleValue);
  [self setActive:self.window!=nil && !self.hidden];
}

- (void)setCodexProgress:(NSUInteger)seen total:(NSUInteger)total {
  _seenCount=seen;
  _progressLabel.text=[NSString stringWithFormat:@"%lu/%lu",(unsigned long)seen,(unsigned long)total];
}

- (void)setOnlineCount:(NSUInteger)count {
  _onlineCount=count;
  _onlineLabel.text=[NSString stringWithFormat:@"在线 %lu",(unsigned long)count];
}

- (void)setActive:(BOOL)active {
  if (_active==active) return;
  _active=active;
  if (!active) { [_displayLink invalidate];_displayLink=nil;_lastFrame=0;return; }
  _lastFrame=CACurrentMediaTime();
  _displayLink=[CADisplayLink displayLinkWithTarget:self selector:@selector(step:)];
  [_displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

- (void)step:(CADisplayLink *)link {
  CFTimeInterval now=link.timestamp;
  CGFloat dt=_lastFrame>0?MIN(.05,MAX(0,now-_lastFrame)):0;
  _lastFrame=now;
  UIView *floor=[_canvas viewWithTag:9002];
  CGFloat maxX=CGRectGetWidth(floor.bounds)-112;
  BOOL calm=UIAccessibilityIsReduceMotionEnabled();
  for (NativeCrabActor *actor in _actors) {
    actor.verticalVelocity-=1250*dt;
    actor.y=MAX(0,actor.y+actor.verticalVelocity*dt);
    if (actor.y==0 && actor.verticalVelocity<0) actor.verticalVelocity=actor.verticalVelocity < -280?-actor.verticalVelocity*.28:0;
    if (actor.talk>0) { actor.talk-=dt;if (actor.talk<=0) {actor.talk=0;actor.bubble.hidden=YES;} }
    BOOL moving=!calm && actor.y==0 && actor.rest<=0 && actor.talk<=0;
    if (actor.rest>0) actor.rest-=dt;
    else if (moving && arc4random_uniform(10000)<(uint32_t)(dt*1600)) actor.rest=.8+(CGFloat)arc4random_uniform(1800)/1000.0;
    if (moving) actor.x+=actor.velocity*dt;
    if (actor.x<0) { actor.x=0;actor.velocity=fabs(actor.velocity); }
    if (actor.x>maxX) {actor.x=maxX;actor.velocity=-fabs(actor.velocity);}
    UIView *hit=actor.imageView.superview;
    hit.transform=CGAffineTransformMakeTranslation(actor.x,-actor.y);
    CGFloat rotation=moving?sinf((CGFloat)now*1000/95+actor.phase)*5:0;
    actor.imageView.transform=CGAffineTransformMakeRotation(rotation*(CGFloat)M_PI/180.0);
  }
}

- (void)setHidden:(BOOL)hidden {
  [super setHidden:hidden];
  [self setActive:!hidden && self.window!=nil];
}

- (void)didMoveToWindow {
  [super didMoveToWindow];
  [self setActive:!self.hidden && self.window!=nil];
}

- (void)selectMenu:(UIButton *)sender {
  _selectedAction=(NSUInteger)sender.tag;
  [self updateSelectedMarker];
  if (_selectedAction==3) { if (self.onAction) self.onAction(3);return; }
  if (_selectedAction==5) { if (self.onAction) self.onAction(5);return; }
  if (self.onAction) self.onAction(_selectedAction);
}

- (void)updateSelectedMarker {
  UIView *marker=[_canvas viewWithTag:9001];
  marker.frame=CGRectMake(434.78,201.48+65.8125*_selectedAction+17.83,30.16,30.16);
  for (NSUInteger i=0;i<_menuButtons.count;i++) {
    UIButton *button=_menuButtons[i];
    UILabel *label=button.subviews.firstObject;
    label.textColor=i==_selectedAction?UIColor.blackColor:[UIColor colorWithRed:90.0/255 green:93.0/255 blue:107.0/255 alpha:1];
  }
}

- (void)runSelected {
  if (self.onAction) self.onAction(_selectedAction);
}

- (void)openCodex {
  _selectedAction=3;
  if (self.onAction) self.onAction(3);
}

- (void)openSettings {
  _selectedAction=5;
  if (self.onAction) self.onAction(5);
}

- (void)beginAdventure {
  _selectedAction=0;
  if (self.onAction) self.onAction(0);
}

- (void)closeRequested {
  if (self.onClose) self.onClose();
}

- (void)minimize {
  CGAffineTransform target=CGAffineTransformScale(CGAffineTransformMakeTranslation(0,CGRectGetHeight(self.bounds)*.46),.12,.12);
  [UIView animateKeyframesWithDuration:.9 delay:0 options:UIViewKeyframeAnimationOptionCalculationModeCubic animations:^{
    [UIView addKeyframeWithRelativeStartTime:0 relativeDuration:.42 animations:^{self.canvas.transform=CGAffineTransformConcat(CGAffineTransformMakeScale(self.scaleValue,self.scaleValue),target);}];
    [UIView addKeyframeWithRelativeStartTime:.42 relativeDuration:.18 animations:^{self.canvas.alpha=0;}];
    [UIView addKeyframeWithRelativeStartTime:.6 relativeDuration:.4 animations:^{self.canvas.alpha=1;self.canvas.transform=CGAffineTransformMakeScale(self.scaleValue,self.scaleValue);}];
  } completion:nil];
}

- (void)toggleToast {
  _toastVisible=!_toastVisible;
  _toast.hidden=!_toastVisible;
}

- (void)dismissToast {
  _toastVisible=NO;
  _toast.hidden=YES;
}

- (void)showToastMessage:(NSString *)message {
  _toastHeadline.text=message;
  _toastVisible=YES;
  _toast.hidden=NO;
}

- (void)carouselTapped:(UIButton *)sender {
  if (sender.tag<0 || (NSUInteger)sender.tag>=_actors.count) return;
  NativeCrabActor *actor=_actors[(NSUInteger)sender.tag];
  actor.talk=3.2;
  actor.bubble.text=actor.quote;
  actor.bubble.hidden=NO;
  actor.verticalVelocity=420;
  if (self.onCarouselSelect) self.onCarouselSelect(actor.identifier);
}

- (void)togglePopup {
  if (_popup) {[_popup removeFromSuperview];_popup=nil;_popupVisible=NO;return;}
  _popup=[[UIView alloc] initWithFrame:CGRectMake(52.08,54.84,240,246)];
  _popup.backgroundColor=UIColor.whiteColor;
  _popup.layer.cornerRadius=8;
  _popup.layer.borderWidth=1;
  _popup.layer.borderColor=[UIColor colorWithRed:201.0/255 green:204.0/255 blue:214.0/255 alpha:1].CGColor;
  _popup.layer.shadowColor=UIColor.blackColor.CGColor;
  _popup.layer.shadowOpacity=.16;
  _popup.layer.shadowRadius=16;
  _popup.layer.shadowOffset=CGSizeMake(0,5);
  NSArray<NSString *> *names=@[@"新的冒险",@"多人游戏",@"账号",@"螃蟹图鉴",@"预载游戏",@"设置"];
  for (NSUInteger i=0;i<names.count;i++) {
    UIButton *item=[UIButton buttonWithType:UIButtonTypeCustom];
    item.frame=CGRectMake(7,7+38*i,226,38);item.tag=(NSInteger)i;
    item.contentHorizontalAlignment=UIControlContentHorizontalAlignmentLeft;
    item.titleLabel.font=[self inter:14 weight:UIFontWeightRegular];
    [item setTitleColor:[UIColor colorWithRed:27.0/255 green:31.0/255 blue:59.0/255 alpha:1] forState:UIControlStateNormal];
    [item setTitle:[NSString stringWithFormat:@"  %@",names[i]] forState:UIControlStateNormal];
    [item addTarget:self action:@selector(selectMenu:) forControlEvents:UIControlEventTouchUpInside];
    [_popup addSubview:item];
  }
  [_canvas addSubview:_popup];
  _popupVisible=YES;
}

- (void)showTodo {
  [self togglePopup];
}

- (void)dealloc {
  [_displayLink invalidate];
}
@end

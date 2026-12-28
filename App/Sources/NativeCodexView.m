#import "NativeCodexView.h"
#import <CoreText/CoreText.h>
#import <ImageIO/ImageIO.h>

@interface NativeCodexCanvas : UIView
@property(nonatomic,weak) UIButton *backgroundButton;
@end

@implementation NativeCodexCanvas
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
  UIView *hit=[super hitTest:point withEvent:event];
  return hit==self?_backgroundButton:hit;
}
@end

@interface NativeCodexView ()
@property(nonatomic,strong) NativeCodexCanvas *canvas;
@property(nonatomic,strong) UIButton *dismissButton;
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) UIView *content;
@property(nonatomic,strong) NSArray<NSDictionary *> *entries;
@property(nonatomic,strong) NSSet<NSString *> *seenIdentifiers;
@property(nonatomic,strong) UIImageView *portrait;
@property(nonatomic,strong) UIView *detailCard;
@property(nonatomic,strong) UILabel *nameLabel;
@property(nonatomic,strong) UILabel *quote1Label;
@property(nonatomic,strong) UILabel *quote2Label;
@property(nonatomic,strong) UILabel *progressLabel;
@property(nonatomic,copy) NSString *initialIdentifier;
@property(nonatomic) NSUInteger selectedIndex;
@property(nonatomic) CGFloat scaleValue;
@end

@implementation NativeCodexView

- (instancetype)initWithEntries:(NSArray<NSDictionary *> *)entries seenIdentifiers:(NSSet<NSString *> *)seenIdentifiers {
  return [self initWithEntries:entries seenIdentifiers:seenIdentifiers selectedIdentifier:@"ferris"];
}

- (instancetype)initWithEntries:(NSArray<NSDictionary *> *)entries seenIdentifiers:(NSSet<NSString *> *)seenIdentifiers selectedIdentifier:(NSString *)selectedIdentifier {
  self=[super initWithFrame:CGRectZero];
  if (!self) return nil;
  _entries=entries ?: @[];
  _seenIdentifiers=seenIdentifiers ?: [NSSet setWithObject:@"ferris"];
  _initialIdentifier=selectedIdentifier.length?selectedIdentifier:@"ferris";
  _selectedIndex=NSNotFound;
  self.backgroundColor=[UIColor colorWithRed:27.0/255 green:31.0/255 blue:59.0/255 alpha:.85];
  [self registerFonts];
  [self build];
  return self;
}

- (void)registerFonts {
  NSURL *url=[NSBundle.mainBundle URLForResource:@"SmileySans" withExtension:@"ttf" subdirectory:@"TitleAssets"];
  if (url) CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url,kCTFontManagerScopeProcess,NULL);
  url=[NSBundle.mainBundle URLForResource:@"Inter" withExtension:@"ttf" subdirectory:@"TitleAssets"];
  if (url) CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url,kCTFontManagerScopeProcess,NULL);
}

- (UIFont *)smiley:(CGFloat)size {
  return [UIFont fontWithName:@"SmileySans-Oblique" size:size] ?: [UIFont systemFontOfSize:size weight:UIFontWeightRegular];
}

- (UIFont *)inter:(CGFloat)size weight:(UIFontWeight)weight {
  return [UIFont fontWithName:@"Inter-Regular" size:size] ?: [UIFont systemFontOfSize:size weight:weight];
}

- (UILabel *)label:(NSString *)text frame:(CGRect)frame font:(UIFont *)font color:(UIColor *)color alignment:(NSTextAlignment)alignment {
  UILabel *label=[UILabel new];
  label.frame=frame;
  label.text=text;
  label.font=font;
  label.textColor=color;
  label.textAlignment=alignment;
  label.numberOfLines=0;
  return label;
}

- (UIImage *)thumbnail:(NSString *)filename maximum:(CGFloat)maximum {
  if (!filename.length) return nil;
  NSURL *url=[NSBundle.mainBundle URLForResource:[filename stringByDeletingPathExtension] withExtension:filename.pathExtension subdirectory:@"TitleAssets"];
  if (!url) return nil;
  CGImageSourceRef source=CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);
  if (!source) return nil;
  NSDictionary *options=@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,(__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@((NSUInteger)maximum),(__bridge NSString *)kCGImageSourceShouldCache:@NO};
  CGImageRef image=CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)options);
  CFRelease(source);
  if (!image) return nil;
  UIImage *result=[UIImage imageWithCGImage:image];
  CGImageRelease(image);
  return result;
}

- (void)build {
  UIButton *dismiss=[UIButton buttonWithType:UIButtonTypeCustom];
  _dismissButton=dismiss;
  dismiss.accessibilityIdentifier=@"codex.scrim";
  dismiss.accessibilityLabel=@"关闭螃蟹图鉴遮罩";
  self.accessibilityViewIsModal=YES;
  [dismiss addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
  _canvas=[[NativeCodexCanvas alloc] initWithFrame:CGRectMake(0,0,1366,768)];
  _canvas.userInteractionEnabled=YES;
  _canvas.backgroundColor=UIColor.clearColor;
  [self addSubview:_canvas];
  dismiss.frame=CGRectMake(0,0,1366,768);
  _canvas.backgroundButton=dismiss;
  [_canvas addSubview:dismiss];
  _scroll=[[UIScrollView alloc] initWithFrame:CGRectMake(83,22,1200,746)];
  _scroll.backgroundColor=UIColor.clearColor;
  _scroll.alwaysBounceVertical=YES;
  _scroll.showsVerticalScrollIndicator=YES;
  _scroll.indicatorStyle=UIScrollViewIndicatorStyleWhite;
  _scroll.contentSize=CGSizeMake(1200,1477.2);
  _scroll.accessibilityLabel=@"螃蟹图鉴，可滚动";
  [_canvas addSubview:_scroll];
  _content=[[UIView alloc] initWithFrame:CGRectMake(0,0,1200,1477.2)];
  _content.backgroundColor=UIColor.clearColor;
  [_scroll addSubview:_content];
  UILabel *title=[self label:@"螃蟹图鉴" frame:CGRectMake(0,0,1200,39.09) font:[self smiley:34] color:UIColor.whiteColor alignment:NSTextAlignmentCenter];
  title.accessibilityIdentifier=@"codex.title";
  [_content addSubview:title];
  NSUInteger seen=0;
  for (NSDictionary *entry in _entries) if ([_seenIdentifiers containsObject:entry[@"id"]]) seen++;
  _progressLabel=[self label:[NSString stringWithFormat:@"见过 %lu 只，一共 %lu 只。",(unsigned long)seen,(unsigned long)_entries.count] frame:CGRectMake(290,45.09,620,27.17) font:[self inter:17 weight:UIFontWeightRegular] color:[UIColor colorWithRed:223.0/255 green:228.0/255 blue:243.0/255 alpha:1] alignment:NSTextAlignmentCenter];
  _progressLabel.accessibilityIdentifier=@"codex.progress";
  [_content addSubview:_progressLabel];
  [self buildDetailForIndex:[self indexForIdentifier:_initialIdentifier]];
  [self buildGrid];
  UIButton *close=[UIButton buttonWithType:UIButtonTypeCustom];
  close.frame=CGRectMake(557,1423.2,85.6,54);
  close.accessibilityLabel=@"关闭螃蟹图鉴";
  close.accessibilityIdentifier=@"codex.close";
  close.backgroundColor=[UIColor colorWithRed:255.0/255 green:255.0/255 blue:255.0/255 alpha:1];
  close.layer.cornerRadius=10;
  close.layer.borderWidth=1;
  close.layer.borderColor=[UIColor colorWithRed:201.0/255 green:204.0/255 blue:214.0/255 alpha:1].CGColor;
  close.titleLabel.font=[self inter:15 weight:UIFontWeightRegular];
  [close setTitle:@"关闭" forState:UIControlStateNormal];
  [close setTitleColor:[UIColor colorWithRed:27.0/255 green:31.0/255 blue:59.0/255 alpha:1] forState:UIControlStateNormal];
  [close addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
  [_content addSubview:close];
}

- (NSUInteger)indexForIdentifier:(NSString *)identifier {
  NSUInteger index=[_entries indexOfObjectPassingTest:^BOOL(NSDictionary *entry,NSUInteger candidateIndex,BOOL *stop){ (void)candidateIndex;(void)stop;return [entry[@"id"] isEqualToString:identifier]; }];
  return index==NSNotFound?0:index;
}

- (void)buildDetailForIndex:(NSUInteger)index {
  if (index>=_entries.count || ![_seenIdentifiers containsObject:_entries[index][@"id"]]) return;
  NSDictionary *entry=_entries[index];
  _selectedIndex=index;
  if (_detailCard) {
    _portrait.image=[self thumbnail:entry[@"asset"] maximum:512];
    _nameLabel.text=entry[@"name"];
    _quote1Label.text=entry[@"quote1"];
    _quote2Label.text=entry[@"quote2"];
    return;
  }
  UIView *card=[[UIView alloc] initWithFrame:CGRectMake(220,86.27,760,258.2)];
  _detailCard=card;
  card.backgroundColor=UIColor.whiteColor;
  card.layer.cornerRadius=22;
  card.layer.masksToBounds=YES;
  card.tag=9101;
  card.accessibilityLabel=@"已发现螃蟹详情";
  [_content addSubview:card];
  _portrait=[[UIImageView alloc] initWithImage:[self thumbnail:entry[@"asset"] maximum:512]];
  _portrait.frame=CGRectMake(30,24,250,210.2);
  _portrait.contentMode=UIViewContentModeScaleAspectFit;
  [card addSubview:_portrait];
  _nameLabel=[self label:entry[@"name"] frame:CGRectMake(316,72.79,414,42) font:[self smiley:38] color:UIColor.blackColor alignment:NSTextAlignmentLeft];
  [card addSubview:_nameLabel];
  _quote1Label=[self label:entry[@"quote1"] frame:CGRectMake(316,122.59,414,34) font:[self inter:18 weight:UIFontWeightRegular] color:[UIColor colorWithRed:247.0/255 green:76.0/255 blue:0 alpha:1] alignment:NSTextAlignmentLeft];
  [card addSubview:_quote1Label];
  _quote2Label=[self label:entry[@"quote2"] frame:CGRectMake(316,160.59,414,58) font:[self inter:15 weight:UIFontWeightRegular] color:[UIColor colorWithRed:90.0/255 green:93.0/255 blue:107.0/255 alpha:1] alignment:NSTextAlignmentLeft];
  [card addSubview:_quote2Label];
}

- (void)buildGrid {
  CGFloat startX=23,startY=366.47,width=132,height=136.39,gap=14;
  UIColor *unseen=[UIColor colorWithRed:201.0/255 green:208.0/255 blue:222.0/255 alpha:1];
  UIColor *text=[UIColor colorWithRed:86.0/255 green:96.0/255 blue:122.0/255 alpha:1];
  for (NSUInteger i=0;i<_entries.count;i++) {
    NSDictionary *entry=_entries[i];
    NSUInteger col=i%8,row=i/8;
    CGRect frame=CGRectMake(startX+(width+gap)*col,startY+(height+gap)*row,width,height);
    BOOL discovered=[_seenIdentifiers containsObject:entry[@"id"]];
    UIButton *tile=[UIButton buttonWithType:UIButtonTypeCustom];
    tile.frame=frame;
    tile.tag=(NSInteger)i;
    tile.accessibilityLabel=discovered?entry[@"name"]:[NSString stringWithFormat:@"未发现的螃蟹，第 %lu 项",(unsigned long)(i+1)];
    tile.accessibilityTraits=discovered?UIAccessibilityTraitButton:(UIAccessibilityTraitButton|UIAccessibilityTraitNotEnabled);
    tile.accessibilityIdentifier=[@"codex.tile." stringByAppendingString:entry[@"id"]];
    tile.backgroundColor=discovered?UIColor.whiteColor:unseen;
    tile.layer.cornerRadius=16;
    tile.clipsToBounds=YES;
    if (discovered) {
      UIImageView *image=[[UIImageView alloc] initWithImage:[self thumbnail:entry[@"asset"] maximum:196]];
      image.frame=CGRectMake(9,12,width-18,82);
      image.contentMode=UIViewContentModeScaleAspectFit;
      image.userInteractionEnabled=NO;
      [tile addSubview:image];
      UILabel *label=[self label:entry[@"name"] frame:CGRectMake(5,99,width-10,25) font:[self smiley:13] color:[UIColor colorWithRed:27.0/255 green:31.0/255 blue:59.0/255 alpha:1] alignment:NSTextAlignmentCenter];
      [tile addSubview:label];
    } else {
      UIImageView *silhouette=[[UIImageView alloc] initWithImage:[self thumbnail:entry[@"asset"] maximum:196]];
      silhouette.frame=CGRectMake(9,12,width-18,82);
      silhouette.contentMode=UIViewContentModeScaleAspectFit;
      silhouette.image=[silhouette.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
      silhouette.tintColor=[UIColor colorWithRed:159.0/255 green:166.0/255 blue:181.0/255 alpha:1];
      silhouette.userInteractionEnabled=NO;
      [tile addSubview:silhouette];
      UILabel *question=[self label:@"?" frame:CGRectMake(0,99,width,25) font:[self smiley:16] color:text alignment:NSTextAlignmentCenter];
      [tile addSubview:question];
    }
    [tile addTarget:self action:@selector(selectTile:) forControlEvents:UIControlEventTouchUpInside];
    [_content addSubview:tile];
  }
}

- (void)selectTile:(UIButton *)sender {
  NSUInteger index=(NSUInteger)sender.tag;
  if (index>=_entries.count || ![_seenIdentifiers containsObject:_entries[index][@"id"]]) return;
  _selectedIndex=index;
  [self buildDetailForIndex:index];
}

- (void)collectButtonsInView:(UIView *)view into:(NSMutableArray<UIButton *> *)buttons {
  for (UIView *child in view.subviews) {
    if ([child isKindOfClass:UIButton.class]) [buttons addObject:(UIButton *)child];
    [self collectButtonsInView:child into:buttons];
  }
}

- (BOOL)isEffectivelyVisible:(UIView *)view {
  for (UIView *current=view;current && current!=self;current=current.superview) {
    if (current.hidden || !current.userInteractionEnabled || current.alpha<0.01) return NO;
  }
  return YES;
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
  UIView *hit=[super hitTest:point withEvent:event];
  if ([hit isKindOfClass:UIButton.class]) return hit;
  if (!CGRectContainsPoint(self.bounds,point) || !_canvas) return hit;
  NSMutableArray<UIButton *> *buttons=[NSMutableArray array];
  [self collectButtonsInView:_canvas into:buttons];
  UIButton *best=nil;
  CGFloat bestDistance=CGFLOAT_MAX;
  for (UIButton *button in buttons) {
    if (!button.enabled || ![self isEffectivelyVisible:button]) continue;
    CGRect visible=[button convertRect:button.bounds toView:self];
    CGFloat width=MAX(44,CGRectGetWidth(visible));
    CGFloat height=MAX(44,CGRectGetHeight(visible));
    CGRect target=CGRectMake(CGRectGetMidX(visible)-width/2,CGRectGetMidY(visible)-height/2,width,height);
    if (!CGRectContainsPoint(target,point)) continue;
    CGFloat dx=CGRectGetMidX(visible)-point.x;
    CGFloat dy=CGRectGetMidY(visible)-point.y;
    CGFloat distance=dx*dx+dy*dy;
    if (distance<bestDistance) {best=button;bestDistance=distance;}
  }
  return best ?: hit;
}

- (void)close {
  if (self.onClose) self.onClose();
}

- (void)layoutSubviews {
  [super layoutSubviews];
  _dismissButton.frame=CGRectMake(0,0,1366,768);
  CGFloat scale=MIN(CGRectGetWidth(self.bounds)/1366.0,CGRectGetHeight(self.bounds)/768.0);
  _canvas.bounds=CGRectMake(0,0,1366,768);
  _canvas.center=CGPointMake(CGRectGetMidX(self.bounds),CGRectGetMidY(self.bounds));
  _canvas.transform=CGAffineTransformMakeScale(scale,scale);
}
@end

#import <UIKit/UIKit.h>
#import "RattleEngine.h"
#import "NativeStage.h"
#import "OriginalCardRuntime.h"
#import "NativeHomeChrome.h"
#import "NativeCodexView.h"
@interface NativeGame:UIViewController {
  RattleGame game;
  RattleGame savedGame;
  BOOL hasSaved;
  NSDictionary *content;
  NSDictionary *originalCatalog;
  NSDictionary *assets;
  NSInteger originalSection;
  NSUInteger originalPage;
  NSDictionary *crabsByID;
  NSMutableDictionary *stringsByKey;
  NSString *language;
  UILabel *titleLine;
  UILabel *statusLine;
  UILabel *speakerLine;
  UILabel *storyLine;
  UILabel *noteLine;
  UIImageView *hero;
  UIImageView *foe;
  NativeHomeChrome *homeChrome;
  NativeCodexView *codexView;
  NativeStage *nativeStage;
  OriginalCardRuntime *originalRuntime;
  BOOL displayedOriginalHome;
  BOOL originalBattle;
  NSString *originalError;
  UIVisualEffectView *storyPanel;
  UIStackView *buttons;
  UIScrollView *collectionScroll;
  UILabel *collectionText;
  NSMutableArray<UIButton *> *actions;
  NSURLSessionDownloadTask *task;
  NSUInteger assetRevision;
  NSString *activeFoe;
}
@end

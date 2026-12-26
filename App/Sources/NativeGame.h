#import <UIKit/UIKit.h>
#import "RattleEngine.h"
#import "NativeStage.h"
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
  NativeStage *nativeStage;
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

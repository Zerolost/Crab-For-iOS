#import <Foundation/Foundation.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, NativeContentStoreStatus) {
  NativeContentStoreStatusMissing = 0,
  NativeContentStoreStatusChecking,
  NativeContentStoreStatusDownloading,
  NativeContentStoreStatusStaging,
  NativeContentStoreStatusVerifying,
  NativeContentStoreStatusPartial,
  NativeContentStoreStatusReady,
  NativeContentStoreStatusOfflineReady,
  NativeContentStoreStatusFailed,
  NativeContentStoreStatusCancelled,
  NativeContentStoreStatusRollingBack
};

typedef void (^NativeContentStoreProgressHandler)(NativeContentStoreStatus status, NSUInteger completedFiles, NSUInteger totalFiles, uint64_t completedBytes, uint64_t totalBytes);
typedef void (^NativeContentStoreCompletionHandler)(NativeContentStoreStatus status, NSError * _Nullable error);

@interface NativeContentStore : NSObject <NSURLSessionDownloadDelegate, NSURLSessionTaskDelegate>

@property (nonatomic, readonly) NativeContentStoreStatus status;
@property (nonatomic, readonly, getter=isLaunchAuthorized) BOOL launchAuthorized;
@property (nonatomic, readonly, copy) NSString *revision;
@property (nonatomic, readonly, copy) NSString *manifestSHA256;
@property (nonatomic, readonly, copy) NSString *contentSHA256;
@property (nonatomic, readonly, copy) NSArray<NSString *> *completionBlockers;
@property (nonatomic, readonly, nullable) NSURL *installedContentRootURL;

- (nullable instancetype)initWithBundle:(NSBundle *)bundle error:(NSError * _Nullable * _Nullable)error;
- (NativeContentStoreStatus)checkInstalledContent:(NSError * _Nullable * _Nullable)error;
- (BOOL)startDownloadWithProgress:(NativeContentStoreProgressHandler _Nullable)progress completion:(NativeContentStoreCompletionHandler _Nullable)completion error:(NSError * _Nullable * _Nullable)error;
- (void)cancelDownload;
- (BOOL)activateStagedContent:(NSError * _Nullable * _Nullable)error;
- (BOOL)discardStagingRevision:(NSError * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END

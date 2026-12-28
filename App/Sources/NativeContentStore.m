#import "NativeContentStore.h"
#import <CommonCrypto/CommonDigest.h>
#import <CoreFoundation/CoreFoundation.h>
#import <math.h>
#import <errno.h>
#import <fcntl.h>
#import <sys/stat.h>
#import <unistd.h>

static NSString * const NativeContentStoreErrorDomain = @"NativeContentStoreErrorDomain";
static NSString * const NativeContentStorePrefix = @"https://raw.githubusercontent.com/xiaohuangbo/Rattle-vs-Rust-adventure/f0b230de1929520aff5f9ed4a2a231f0dcc32eea/";
static NSString * const NativeContentStoreCommit = @"f0b230de1929520aff5f9ed4a2a231f0dcc32eea";
static NSString * const NativeContentStoreRemoteTree = @"5b8bc0ab022cb68e9450a8bbdc01d9c5926ca8a4";
static NSString * const NativeContentStoreFileSetSHA256 = @"5dbfd7210bce8d738d07aabf027526a3ed5e549874d5235c2c64452247f0f9fd";
static NSUInteger const NativeContentStoreExpectedFiles = 1464;
static uint64_t const NativeContentStoreExpectedBytes = 231806186;
static NSUInteger const NativeContentStoreConcurrency = 4;

typedef NS_ENUM(NSInteger, NativeContentStoreErrorCode) {
  NativeContentStoreErrorManifest = 1,
  NativeContentStoreErrorPath,
  NativeContentStoreErrorIntegrity,
  NativeContentStoreErrorNetwork,
  NativeContentStoreErrorState,
  NativeContentStoreErrorStorage,
  NativeContentStoreErrorIncomplete
};

static NSError *NativeContentStoreMakeError(NativeContentStoreErrorCode code, NSString *message) {
  return [NSError errorWithDomain:NativeContentStoreErrorDomain code:code userInfo:@{NSLocalizedDescriptionKey:message}];
}

static void NativeContentStoreSetError(NSError * _Nullable * _Nullable output, NSError *error) {
  if (output) *output=error;
}

static BOOL NativeContentStoreInvalidManifestAt(NSError **error, NSInteger line) {
  if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorManifest,[NSString stringWithFormat:@"Manifest schema, pinned source, transport, paths, counts, hashes, or blockers failed strict validation at line %ld.",(long)line]);
  return NO;
}
#define NativeContentStoreInvalidManifest(error) NativeContentStoreInvalidManifestAt(error,__LINE__)

static BOOL NativeContentStoreHasKeys(NSDictionary *dictionary, NSArray<NSString *> *keys) {
  if (dictionary.count!=keys.count) return NO;
  return [[NSSet setWithArray:dictionary.allKeys] isEqualToSet:[NSSet setWithArray:keys]];
}

static BOOL NativeContentStoreBoolean(id value, BOOL *result) {
  if (![value isKindOfClass:NSNumber.class]) return NO;
  if (CFGetTypeID((__bridge CFTypeRef)value)!=CFBooleanGetTypeID()) return NO;
  if (result) *result=[value boolValue];
  return YES;
}

static BOOL NativeContentStoreUnsignedInteger(id value, uint64_t *result) {
  if (![value isKindOfClass:NSNumber.class]) return NO;
  if (CFGetTypeID((__bridge CFTypeRef)value)==CFBooleanGetTypeID()) return NO;
  double number=[value doubleValue];
  if (!isfinite(number) || number<0.0 || number>9007199254740991.0 || number!=(double)(uint64_t)number) return NO;
  if (result) *result=[value unsignedLongLongValue];
  return YES;
}

static BOOL NativeContentStoreIsHex(NSString *value, NSUInteger length) {
  if (![value isKindOfClass:NSString.class] || value.length!=length) return NO;
  for (NSUInteger index=0;index<value.length;index++) {
    unichar character=[value characterAtIndex:index];
    if (!((character>='0' && character<='9') || (character>='a' && character<='f'))) return NO;
  }
  return YES;
}

static NSString *NativeContentStoreHashData(NSData *data) {
  if (data.length>UINT32_MAX) return nil;
  unsigned char digest[CC_SHA256_DIGEST_LENGTH];
  if (!CC_SHA256(data.bytes,(CC_LONG)data.length,digest)) return nil;
  NSMutableString *result=[NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH*2];
  for (NSUInteger index=0;index<sizeof(digest);index++) [result appendFormat:@"%02x",digest[index]];
  return result;
}

static NSString *NativeContentStoreFileSetDigest(NSArray<NSDictionary<NSString *,id> *> *files, NSError **error) {
  NSArray<NSDictionary<NSString *,id> *> *ordered=[files sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *left, NSDictionary *right) {
    return [left[@"path"] compare:right[@"path"] options:NSLiteralSearch];
  }];
  NSMutableData *canonical=[NSMutableData data];
  const unsigned char openBracket='[';
  const unsigned char closeBracket=']';
  const unsigned char comma=',';
  [canonical appendBytes:&openBracket length:1];
  for (NSUInteger index=0;index<ordered.count;index++) {
    NSDictionary<NSString *,id> *entry=ordered[index];
    uint64_t bytes=0;
    if (!NativeContentStoreUnsignedInteger(entry[@"bytes"],&bytes) || ![entry[@"path"] isKindOfClass:NSString.class] || ![entry[@"sha256"] isKindOfClass:NSString.class]) return nil;
    NSString *size=[NSString stringWithFormat:@"%llu",bytes];
    NSData *sizeData=[size dataUsingEncoding:NSASCIIStringEncoding];
    NSData *pathData=[entry[@"path"] dataUsingEncoding:NSUTF8StringEncoding];
    NSData *hashData=[entry[@"sha256"] dataUsingEncoding:NSUTF8StringEncoding];
    if (!sizeData || !pathData || !hashData) return nil;
    if (index>0) [canonical appendBytes:&comma length:1];
    [canonical appendBytes:"{\"bytes\":" length:9];
    [canonical appendData:sizeData];
    [canonical appendBytes:",\"path\":\"" length:9];
    [canonical appendData:pathData];
    [canonical appendBytes:"\",\"sha256\":\"" length:12];
    [canonical appendData:hashData];
    [canonical appendBytes:"\"}" length:2];
  }
  [canonical appendBytes:&closeBracket length:1];
  if (canonical.length>UINT32_MAX) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"The canonical file-set is too large to hash.");
    return nil;
  }
  unsigned char digest[CC_SHA256_DIGEST_LENGTH];
  if (!CC_SHA256(canonical.bytes,(CC_LONG)canonical.length,digest)) return nil;
  NSMutableString *result=[NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH*2];
  for (NSUInteger index=0;index<sizeof(digest);index++) [result appendFormat:@"%02x",digest[index]];
  return result;
}

static NSString *NativeContentStoreHashFile(NSURL *url, NSError **error) {
  int descriptor=open(url.fileSystemRepresentation,O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK);
  if (descriptor<0) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Unable to open a staged file without following links.");
    return nil;
  }
  struct stat status;
  if (fstat(descriptor,&status)!=0 || !S_ISREG(status.st_mode) || status.st_size<0) {
    close(descriptor);
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"A staged content path is not a regular file.");
    return nil;
  }
  CC_SHA256_CTX context;
  if (CC_SHA256_Init(&context)!=1) {
    close(descriptor);
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Unable to initialize SHA-256.");
    return nil;
  }
  uint8_t buffer[65536];
  BOOL failed=NO;
  while (YES) {
    ssize_t count=read(descriptor,buffer,sizeof(buffer));
    if (count<0 && errno==EINTR) continue;
    if (count<0) {
      failed=YES;
      if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Unable to read a staged file without following links.");
      break;
    }
    if (count==0) break;
    if (CC_SHA256_Update(&context,buffer,(CC_LONG)count)!=1) {
      failed=YES;
      if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Unable to hash the staged file.");
      break;
    }
  }
  close(descriptor);
  if (failed) return nil;
  unsigned char digest[CC_SHA256_DIGEST_LENGTH];
  if (CC_SHA256_Final(digest,&context)!=1) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Unable to finalize SHA-256.");
    return nil;
  }
  NSMutableString *result=[NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH*2];
  for (NSUInteger index=0;index<sizeof(digest);index++) [result appendFormat:@"%02x",digest[index]];
  return result;
}

static BOOL NativeContentStoreIsDirectoryWithoutFollowing(NSURL *url) {
  struct stat status;
  return url.isFileURL && lstat(url.fileSystemRepresentation,&status)==0 && S_ISDIR(status.st_mode);
}

static BOOL NativeContentStoreIsRegularFileWithoutFollowing(NSURL *url, struct stat *output) {
  struct stat status;
  if (!url.isFileURL || lstat(url.fileSystemRepresentation,&status)!=0 || !S_ISREG(status.st_mode)) return NO;
  if (output) *output=status;
  return YES;
}

static BOOL NativeContentStoreIsSafeRelativePath(id value) {
  if (![value isKindOfClass:NSString.class]) return NO;
  NSString *path=value;
  if (path.length==0 || [path hasPrefix:@"/"] || [path containsString:@"\\"] || [path containsString:@"%"] || [path containsString:@"?"] || [path containsString:@"#"]) return NO;
  BOOL allowedRoot=[path hasPrefix:@"reference/"] || [path hasPrefix:@"original/assets/"] || [path isEqual:@"original/packs/index-ffb0a4d1a1.json"];
  if (!allowedRoot) return NO;
  for (NSString *component in [path componentsSeparatedByString:@"/"]) {
    if (component.length==0 || [component isEqualToString:@"."] || [component isEqualToString:@".."] || [component containsString:@":"]) return NO;
    for (NSUInteger index=0;index<component.length;index++) {
      unichar character=[component characterAtIndex:index];
      BOOL allowed=(character>='a' && character<='z') || (character>='A' && character<='Z') || (character>='0' && character<='9') || character=='.' || character=='_' || character=='-';
      if (!allowed) return NO;
    }
  }
  return YES;
}

static BOOL NativeContentStoreIsPath(id value) {
  if (!NativeContentStoreIsSafeRelativePath(value)) return NO;
  NSString *extension=[(NSString *)value pathExtension].lowercaseString;
  NSSet<NSString *> *forbidden=[NSSet setWithArray:@[@"pak"]];
  return ![forbidden containsObject:extension];
}

@interface NativeContentStore ()
@property (nonatomic, readwrite) NativeContentStoreStatus status;
@property (nonatomic, readwrite, getter=isLaunchAuthorized) BOOL launchAuthorized;
@property (nonatomic, readwrite, copy) NSString *revision;
@property (nonatomic, readwrite, copy) NSString *manifestSHA256;
@property (nonatomic, readwrite, copy) NSString *contentSHA256;
@property (nonatomic, readwrite, copy) NSArray<NSString *> *completionBlockers;
@property (nonatomic, readwrite, nullable) NSURL *installedContentRootURL;
@property (nonatomic, strong) NSBundle *bundle;
@property (nonatomic, strong) NSData *manifestData;
@property (nonatomic, copy) NSArray<NSDictionary<NSString *,id> *> *files;
@property (nonatomic, copy) NSURL *contentRoot;
@property (nonatomic) uint64_t totalBytes;
@property (nonatomic) BOOL completeContent;
@property (nonatomic) BOOL runtimeParityVerified;
@property (nonatomic) BOOL sourceProvenanceVerified;
@property (nonatomic) BOOL downloadEnabled;
@property (nonatomic) NSUInteger blockerCount;
@property (nonatomic, strong) dispatch_queue_t stateQueue;
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *,NSDictionary<NSString *,id> *> *activeEntries;
@property (nonatomic, strong) NSMutableArray<NSDictionary<NSString *,id> *> *pendingEntries;
@property (nonatomic, strong) NSMutableSet<NSString *> *verifiedPaths;
@property (nonatomic) uint64_t completedBytes;
@property (nonatomic, copy) NativeContentStoreProgressHandler progressHandler;
@property (nonatomic, copy) NativeContentStoreCompletionHandler completionHandler;
@property (nonatomic) BOOL downloadInProgress;
@property (nonatomic) BOOL terminal;
- (BOOL)validateManifest:(NSDictionary *)root error:(NSError **)error;
- (NSURL *)stagingURL;
- (NSURL *)versionsURL;
- (NSURL *)activeRecordURL;
- (BOOL)ensureDirectoryAtURL:(NSURL *)url error:(NSError **)error;
- (NSURL *)fileURLForEntry:(NSDictionary<NSString *,id> *)entry underRoot:(NSURL *)root createParents:(BOOL)create error:(NSError **)error;
- (BOOL)fileAtURL:(NSURL *)url matchesEntry:(NSDictionary<NSString *,id> *)entry error:(NSError **)error;
- (NSDictionary<NSString *,id> *)receiptDictionary;
- (BOOL)writeReceiptAtRoot:(NSURL *)root error:(NSError **)error;
- (BOOL)receiptAtRoot:(NSURL *)root error:(NSError **)error;
- (BOOL)verifyAllFilesAtRoot:(NSURL *)root error:(NSError **)error;
- (void)emitProgress;
- (void)finishWithStatus:(NativeContentStoreStatus)status error:(NSError *)error;
- (BOOL)downloadURLIsPinned:(NSURL *)url;
- (void)pumpDownloads;
- (void)failDownload:(NSError *)error;
- (void)cancelActiveTasks;
- (void)finishStaging;
@end

@implementation NativeContentStore

- (nullable instancetype)initWithBundle:(NSBundle *)bundle error:(NSError * _Nullable * _Nullable)error {
  self=[super init];
  if (!self) return nil;
  _bundle=bundle;
  _stateQueue=dispatch_queue_create("NativeContentStore.state",DISPATCH_QUEUE_SERIAL);
  _status=NativeContentStoreStatusMissing;
  _activeEntries=[NSMutableDictionary dictionary];
  _pendingEntries=[NSMutableArray array];
  _verifiedPaths=[NSMutableSet set];
  NSURL *manifestURL=[bundle URLForResource:@"native-content-manifest" withExtension:@"json"];
  NSError *readError=nil;
  NSData *data=manifestURL?[NSData dataWithContentsOfURL:manifestURL options:NSDataReadingMappedIfSafe error:&readError]:nil;
  if (!data) {
    NativeContentStoreSetError(error,readError ?: NativeContentStoreMakeError(NativeContentStoreErrorManifest,@"Bundled native-content-manifest.json is missing."));
    return nil;
  }
  id parsed=[NSJSONSerialization JSONObjectWithData:data options:0 error:&readError];
  if (![parsed isKindOfClass:NSDictionary.class] || ![self validateManifest:parsed error:&readError]) {
    NativeContentStoreSetError(error,readError ?: NativeContentStoreMakeError(NativeContentStoreErrorManifest,@"The bundled content manifest is invalid."));
    return nil;
  }
  _manifestData=data;
  _manifestSHA256=NativeContentStoreHashData(data);
  if (!_manifestSHA256) {
    NativeContentStoreSetError(error,NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Unable to hash the bundled manifest."));
    return nil;
  }
  NSDictionary *root=parsed;
  NSDictionary *source=root[@"source"];
  BOOL perFile=NO,remoteAuthorized=NO,transportEnabled=NO,runtimeParity=NO,mediaRights=NO;
  NativeContentStoreBoolean(source[@"perFileRemoteIdentityVerified"],&perFile);
  NativeContentStoreBoolean(source[@"remoteDeliveryAuthorized"],&remoteAuthorized);
  NativeContentStoreBoolean(root[@"transport"][@"enabled"],&transportEnabled);
  NativeContentStoreBoolean(root[@"contentPolicy"][ @"mediaRemoteRightsVerified"],&mediaRights);
  NativeContentStoreBoolean(root[@"runtimeParityVerified"],&runtimeParity);
  _sourceProvenanceVerified=perFile && [source[@"remoteTreeSha"] isEqual:NativeContentStoreRemoteTree] && [source[@"fileSetSha256"] isEqual:NativeContentStoreFileSetSHA256];
  _downloadEnabled=remoteAuthorized && transportEnabled && mediaRights;
  _runtimeParityVerified=runtimeParity;
  _revision=[NSString stringWithFormat:@"%@-%@",source[@"commit"],[_manifestSHA256 substringToIndex:16]];
  NSURL *applicationSupport=[NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask].firstObject;
  if (!applicationSupport) {
    NativeContentStoreSetError(error,NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"The app Application Support directory is unavailable."));
    return nil;
  }
  _contentRoot=[applicationSupport URLByAppendingPathComponent:@"Content" isDirectory:YES];
  _files=[root[@"files"] sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *left, NSDictionary *right) {
    return [left[@"path"] compare:right[@"path"] options:NSLiteralSearch];
  }];
  NSMutableData *canonical=[NSMutableData data];
  for (NSDictionary *entry in _files) {
    NSData *pathData=[entry[@"path"] dataUsingEncoding:NSUTF8StringEncoding];
    NSData *hashData=[entry[@"sha256"] dataUsingEncoding:NSUTF8StringEncoding];
    NSString *size=[NSString stringWithFormat:@"%llu",[entry[@"bytes"] unsignedLongLongValue]];
    NSData *sizeData=[size dataUsingEncoding:NSUTF8StringEncoding];
    const unsigned char separator=0;
    [canonical appendData:pathData];
    [canonical appendBytes:&separator length:1];
    [canonical appendData:sizeData];
    [canonical appendBytes:&separator length:1];
    [canonical appendData:hashData];
    [canonical appendBytes:"\n" length:1];
  }
  _contentSHA256=NativeContentStoreHashData(canonical);
  _totalBytes=[root[@"counts"][@"bytes"] unsignedLongLongValue];
  BOOL complete=NO;
  NativeContentStoreBoolean(root[@"payloadComplete"],&complete);
  _completeContent=complete;
  NativeContentStoreBoolean(root[@"runtimeParityVerified"],&_runtimeParityVerified);
  NSArray *manifestBlockers=root[@"completionBlockers"];
  _completionBlockers=[manifestBlockers isKindOfClass:NSArray.class] ? [manifestBlockers copy] : @[];
  _blockerCount=_completionBlockers.count;
  if (!_contentSHA256) {
    NativeContentStoreSetError(error,NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Unable to hash the content inventory."));
    return nil;
  }
  return self;
}


- (BOOL)validateManifest:(NSDictionary *)root error:(NSError **)error {
  NSArray *rootKeys=@[@"schemaVersion",@"kind",@"payloadComplete",@"runtimeParityVerified",@"source",@"transport",@"contentPolicy",@"counts",@"completionBlockers",@"files"];
  if (!NativeContentStoreHasKeys(root,rootKeys)) return NativeContentStoreInvalidManifest(error);
  uint64_t schema=0;
  BOOL payloadComplete=NO,runtimeParity=NO;
  if (!NativeContentStoreUnsignedInteger(root[@"schemaVersion"],&schema) || schema!=2 || ![root[@"kind"] isEqual:@"native-content-closure"] || !NativeContentStoreBoolean(root[@"payloadComplete"],&payloadComplete) || !NativeContentStoreBoolean(root[@"runtimeParityVerified"],&runtimeParity)) return NativeContentStoreInvalidManifest(error);
  NSArray *blockers=root[@"completionBlockers"];
  if (![blockers isKindOfClass:NSArray.class]) return NativeContentStoreInvalidManifest(error);
  for (id blocker in blockers) if (![blocker isKindOfClass:NSString.class] || [blocker length]==0) return NativeContentStoreInvalidManifest(error);
  NSDictionary *source=root[@"source"];
  if (![source isKindOfClass:NSDictionary.class] || !NativeContentStoreHasKeys(source,@[@"repository",@"commit",@"remoteTreeSha",@"fileSetSha256",@"perFileRemoteIdentityVerified",@"remoteDeliveryAuthorized",@"remoteMediaRightsVerified",@"provenance"])) return NativeContentStoreInvalidManifest(error);
  BOOL perFile=NO,remoteAuthorized=NO,sourceMediaRights=NO;
  if (![source[@"repository"] isEqual:@"xiaohuangbo/Rattle-vs-Rust-adventure"] || ![source[@"commit"] isEqual:NativeContentStoreCommit] || !NativeContentStoreIsHex(source[@"remoteTreeSha"],40) || ![source[@"remoteTreeSha"] isEqual:NativeContentStoreRemoteTree] || !NativeContentStoreIsHex(source[@"fileSetSha256"],64) || ![source[@"fileSetSha256"] isEqual:NativeContentStoreFileSetSHA256] || !NativeContentStoreBoolean(source[@"perFileRemoteIdentityVerified"],&perFile) || !NativeContentStoreBoolean(source[@"remoteDeliveryAuthorized"],&remoteAuthorized) || !NativeContentStoreBoolean(source[@"remoteMediaRightsVerified"],&sourceMediaRights) || ![source[@"provenance"] isKindOfClass:NSString.class] || (remoteAuthorized && (!perFile || !sourceMediaRights))) return NativeContentStoreInvalidManifest(error);
  NSDictionary *transport=root[@"transport"];
  if (![transport isKindOfClass:NSDictionary.class] || !NativeContentStoreHasKeys(transport,@[@"urlPrefix",@"httpsOnly",@"allowedRoots",@"maxConcurrentRequests",@"enabled"])) return NativeContentStoreInvalidManifest(error);
  BOOL httpsOnly=NO,transportEnabled=NO;
  uint64_t maximum=0;
  NSArray *allowedRoots=transport[@"allowedRoots"];
  if (![transport[@"urlPrefix"] isEqual:NativeContentStorePrefix] || !NativeContentStoreBoolean(transport[@"httpsOnly"],&httpsOnly) || !httpsOnly || !NativeContentStoreBoolean(transport[@"enabled"],&transportEnabled) || (transportEnabled && !remoteAuthorized) || !NativeContentStoreUnsignedInteger(transport[@"maxConcurrentRequests"],&maximum) || maximum==0 || maximum>NativeContentStoreConcurrency || ![allowedRoots isKindOfClass:NSArray.class] || ![[NSSet setWithArray:allowedRoots] isEqualToSet:[NSSet setWithArray:@[@"reference/",@"original/assets/",@"original/packs/"]]]) return NativeContentStoreInvalidManifest(error);
  NSDictionary *policy=root[@"contentPolicy"];
  if (![policy isKindOfClass:NSDictionary.class] || !NativeContentStoreHasKeys(policy,@[@"nativeUsesLooseAssets",@"encryptedPackCount",@"encryptedPacksRequiredForNativeRuntime",@"encryptedPacksReason",@"mediaLocalCopiesPresent",@"mediaRemoteRightsVerified"])) return NativeContentStoreInvalidManifest(error);
  BOOL loose=NO,packsRequired=NO,mediaLocal=NO,mediaRights=NO;
  uint64_t packCount=0;
  if (!NativeContentStoreBoolean(policy[@"nativeUsesLooseAssets"],&loose) || !loose || !NativeContentStoreUnsignedInteger(policy[@"encryptedPackCount"],&packCount) || packCount!=440 || !NativeContentStoreBoolean(policy[@"encryptedPacksRequiredForNativeRuntime"],&packsRequired) || packsRequired || ![policy[@"encryptedPacksReason"] isKindOfClass:NSString.class] || !NativeContentStoreBoolean(policy[@"mediaLocalCopiesPresent"],&mediaLocal) || !mediaLocal || !NativeContentStoreBoolean(policy[@"mediaRemoteRightsVerified"],&mediaRights) || sourceMediaRights!=mediaRights || (remoteAuthorized && !mediaRights)) return NativeContentStoreInvalidManifest(error);
  NSDictionary *counts=root[@"counts"];
  NSArray *countKeys=@[@"files",@"bytes",@"catalogDataFiles",@"packIndexFiles",@"mediaFiles",@"modelFiles",@"sceneAssetFiles",@"fontFiles",@"environmentFiles",@"encryptedPacksExcluded"];
  if (![counts isKindOfClass:NSDictionary.class] || !NativeContentStoreHasKeys(counts,countKeys)) return NativeContentStoreInvalidManifest(error);
  uint64_t countFiles=0,countBytes=0,countCatalog=0,countPackIndex=0,countMedia=0,countModels=0,countScene=0,countFonts=0,countEnvironment=0,countPaks=0;
  if (!NativeContentStoreUnsignedInteger(counts[@"files"],&countFiles) || countFiles!=NativeContentStoreExpectedFiles || !NativeContentStoreUnsignedInteger(counts[@"bytes"],&countBytes) || countBytes!=NativeContentStoreExpectedBytes || !NativeContentStoreUnsignedInteger(counts[@"catalogDataFiles"],&countCatalog) || countCatalog!=6 || !NativeContentStoreUnsignedInteger(counts[@"packIndexFiles"],&countPackIndex) || countPackIndex!=1 || !NativeContentStoreUnsignedInteger(counts[@"mediaFiles"],&countMedia) || countMedia!=287 || !NativeContentStoreUnsignedInteger(counts[@"modelFiles"],&countModels) || countModels!=199 || !NativeContentStoreUnsignedInteger(counts[@"sceneAssetFiles"],&countScene) || countScene!=957 || !NativeContentStoreUnsignedInteger(counts[@"fontFiles"],&countFonts) || countFonts!=8 || !NativeContentStoreUnsignedInteger(counts[@"environmentFiles"],&countEnvironment) || countEnvironment!=6 || !NativeContentStoreUnsignedInteger(counts[@"encryptedPacksExcluded"],&countPaks) || countPaks!=440) return NativeContentStoreInvalidManifest(error);
  NSArray *files=root[@"files"];
  if (![files isKindOfClass:NSArray.class] || files.count!=countFiles) return NativeContentStoreInvalidManifest(error);
  NSMutableSet<NSString *> *paths=[NSMutableSet setWithCapacity:files.count];
  uint64_t summedBytes=0;
  NSUInteger catalogFiles=0,packIndexFiles=0,mediaFiles=0,modelFiles=0,sceneFiles=0,fontFiles=0,environmentFiles=0;
  NSSet<NSString *> *roles=[NSSet setWithArray:@[@"catalog-data",@"pack-index",@"audio-video",@"scene-asset",@"model-data",@"font",@"image-environment"]];
  for (id object in files) {
    if (![object isKindOfClass:NSDictionary.class] || !NativeContentStoreHasKeys(object,@[@"path",@"role",@"bytes",@"sha256",@"remoteURL"])) return NativeContentStoreInvalidManifest(error);
    NSDictionary *entry=object;
    NSString *path=entry[@"path"];
    NSString *role=entry[@"role"];
    uint64_t bytes=0;
    if (!NativeContentStoreIsSafeRelativePath(path) || [paths containsObject:path] || ![roles containsObject:role] || !NativeContentStoreUnsignedInteger(entry[@"bytes"],&bytes) || !NativeContentStoreIsHex(entry[@"sha256"],64) || ![entry[@"remoteURL"] isEqual:[NativeContentStorePrefix stringByAppendingString:path]] || (!([path hasPrefix:@"reference/"] || [path hasPrefix:@"original/assets/"] || [path isEqual:@"original/packs/index-ffb0a4d1a1.json"])) || UINT64_MAX-summedBytes<bytes) return NativeContentStoreInvalidManifest(error);
    if ([role isEqual:@"catalog-data"] && ![path hasPrefix:@"reference/"]) return NativeContentStoreInvalidManifest(error);
    if ([role isEqual:@"pack-index"] && ![path isEqual:@"original/packs/index-ffb0a4d1a1.json"]) return NativeContentStoreInvalidManifest(error);
    [paths addObject:path];
    summedBytes+=bytes;
    if ([role isEqual:@"catalog-data"]) catalogFiles++;
    if ([role isEqual:@"pack-index"]) packIndexFiles++;
    if ([role isEqual:@"audio-video"]) mediaFiles++;
    if ([role isEqual:@"model-data"]) modelFiles++;
    if ([role isEqual:@"scene-asset"]) sceneFiles++;
    if ([role isEqual:@"font"]) fontFiles++;
    if ([role isEqual:@"image-environment"]) environmentFiles++;
  }
  NSString *computedFileSet=NativeContentStoreFileSetDigest(files,nil);
  if (!computedFileSet || ![computedFileSet isEqual:source[@"fileSetSha256"]] || summedBytes!=countBytes || catalogFiles!=countCatalog || packIndexFiles!=countPackIndex || mediaFiles!=countMedia || modelFiles!=countModels || sceneFiles!=countScene || fontFiles!=countFonts || environmentFiles!=countEnvironment || !payloadComplete) return NativeContentStoreInvalidManifest(error);
  return YES;
}

- (void)setCurrentStatus:(NativeContentStoreStatus)status authorized:(BOOL)authorized {
  @synchronized (self) {
    self.status=status;
    self.launchAuthorized=authorized;
  }
}

- (NSURL *)stagingURL {
  return [[self.contentRoot URLByAppendingPathComponent:@"Staging" isDirectory:YES] URLByAppendingPathComponent:self.revision isDirectory:YES];
}

- (NSURL *)versionsURL {
  return [self.contentRoot URLByAppendingPathComponent:@"Versions" isDirectory:YES];
}

- (NSURL *)activeRecordURL {
  return [self.contentRoot URLByAppendingPathComponent:@"active.json" isDirectory:NO];
}

- (BOOL)ensureDirectoryAtURL:(NSURL *)url error:(NSError **)error {
  struct stat status;
  if (lstat(url.fileSystemRepresentation,&status)==0) {
    if (S_ISDIR(status.st_mode)) return YES;
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"A content directory is a symlink or non-directory file.");
    return NO;
  }
  if (errno!=ENOENT) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Unable to inspect an app-owned content directory without following links.");
    return NO;
  }
  NSError *createError=nil;
  if (![NSFileManager.defaultManager createDirectoryAtURL:url withIntermediateDirectories:YES attributes:nil error:&createError]) {
    if (error) *error=createError ?: NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Unable to create the app-owned content directory.");
    return NO;
  }
  if (lstat(url.fileSystemRepresentation,&status)!=0 || !S_ISDIR(status.st_mode)) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"The content directory could not be verified without following links.");
    return NO;
  }
  return YES;
}

- (NSURL *)fileURLForEntry:(NSDictionary<NSString *,id> *)entry underRoot:(NSURL *)root createParents:(BOOL)create error:(NSError **)error {
  NSString *path=entry[@"path"];
  if (!NativeContentStoreIsPath(path)) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorPath,@"The manifest contains an unsafe relative path.");
    return nil;
  }
  NSURL *result=root;
  NSArray<NSString *> *components=[path componentsSeparatedByString:@"/"];
  for (NSUInteger index=0;index<components.count;index++) {
    BOOL directory=index+1<components.count;
    result=[result URLByAppendingPathComponent:components[index] isDirectory:directory];
    if (directory && create && ![self ensureDirectoryAtURL:result error:error]) return nil;
    if (directory && !create && !NativeContentStoreIsDirectoryWithoutFollowing(result)) {
      if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"A content path component is missing, symlinked, or not a directory.");
      return nil;
    }
  }
  NSString *rootPath=root.URLByStandardizingPath.path;
  NSString *resultPath=result.URLByStandardizingPath.path;
  NSString *requiredPrefix=[rootPath stringByAppendingString:@"/"];
  if (![resultPath hasPrefix:requiredPrefix]) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorPath,@"The resolved file path escaped its staging root.");
    return nil;
  }
  return result;
}

- (BOOL)fileAtURL:(NSURL *)url matchesEntry:(NSDictionary<NSString *,id> *)entry error:(NSError **)error {
  struct stat status;
  if (!NativeContentStoreIsRegularFileWithoutFollowing(url,&status) || status.st_size<0) return NO;
  uint64_t expected=[entry[@"bytes"] unsignedLongLongValue];
  if ((uint64_t)status.st_size!=expected) return NO;
  NSString *actual=NativeContentStoreHashFile(url,error);
  return actual && [actual isEqualToString:entry[@"sha256"]];
}

- (NSDictionary<NSString *,id> *)receiptDictionary {
  return @{@"schemaVersion":@1,@"revision":self.revision,@"manifestSHA256":self.manifestSHA256,@"contentSHA256":self.contentSHA256,@"files":@(self.files.count),@"bytes":@(self.totalBytes),@"completeContent":@(self.completeContent),@"completionBlockers":@(self.blockerCount)};
}

- (BOOL)writeReceiptAtRoot:(NSURL *)root error:(NSError **)error {
  NSData *data=[NSJSONSerialization dataWithJSONObject:[self receiptDictionary] options:NSJSONWritingSortedKeys error:error];
  if (!data) return NO;
  NSURL *receipt=[root URLByAppendingPathComponent:@"install-receipt.json" isDirectory:NO];
  return [data writeToURL:receipt options:NSDataWritingAtomic error:error];
}

- (BOOL)receiptAtRoot:(NSURL *)root error:(NSError **)error {
  NSURL *url=[root URLByAppendingPathComponent:@"install-receipt.json" isDirectory:NO];
  struct stat receiptStatus;
  if (!NativeContentStoreIsRegularFileWithoutFollowing(url,&receiptStatus) || receiptStatus.st_size<0 || (uint64_t)receiptStatus.st_size>65536) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"The install receipt is missing, a symlink, or not a regular file.");
    return NO;
  }
  NSData *data=[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:error];
  if (!data) return NO;
  id value=[NSJSONSerialization JSONObjectWithData:data options:0 error:error];
  if (![value isKindOfClass:NSDictionary.class] || !NativeContentStoreHasKeys(value,@[@"schemaVersion",@"revision",@"manifestSHA256",@"contentSHA256",@"files",@"bytes",@"completeContent",@"completionBlockers"])) return NO;
  NSDictionary *receipt=value;
  uint64_t schema=0,fileCount=0,bytes=0,blockers=0;
  BOOL complete=NO;
  if (!NativeContentStoreUnsignedInteger(receipt[@"schemaVersion"],&schema) || schema!=1 || ![receipt[@"revision"] isEqual:self.revision] || ![receipt[@"manifestSHA256"] isEqual:self.manifestSHA256] || ![receipt[@"contentSHA256"] isEqual:self.contentSHA256] || !NativeContentStoreUnsignedInteger(receipt[@"files"],&fileCount) || fileCount!=self.files.count || !NativeContentStoreUnsignedInteger(receipt[@"bytes"],&bytes) || bytes!=self.totalBytes || !NativeContentStoreBoolean(receipt[@"completeContent"],&complete) || complete!=self.completeContent || !NativeContentStoreUnsignedInteger(receipt[@"completionBlockers"],&blockers) || blockers!=self.blockerCount) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"The install receipt does not match the bundled manifest.");
    return NO;
  }
  return YES;
}

- (BOOL)verifyAllFilesAtRoot:(NSURL *)root error:(NSError **)error {
  if (!NativeContentStoreIsDirectoryWithoutFollowing(root)) {
    if (error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"The staged content root is missing or unsafe.");
    return NO;
  }
  for (NSDictionary *entry in self.files) {
    NSURL *url=[self fileURLForEntry:entry underRoot:root createParents:NO error:error];
    if (!url || ![self fileAtURL:url matchesEntry:entry error:error]) {
      if (error && !*error) *error=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"A content file is missing or failed size/SHA-256 verification.");
      return NO;
    }
  }
  return YES;
}

- (void)emitProgress {
  NativeContentStoreProgressHandler callback=[self.progressHandler copy];
  if (!callback) return;
  NativeContentStoreStatus status=self.status;
  NSUInteger completed=self.verifiedPaths.count;
  NSUInteger total=self.files.count;
  uint64_t bytes=self.completedBytes;
  uint64_t totalBytes=self.totalBytes;
  dispatch_async(dispatch_get_main_queue(),^{ callback(status,completed,total,bytes,totalBytes); });
}

- (BOOL)downloadURLIsPinned:(NSURL *)url {
  NSURLComponents *parts=[NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
  if (!parts || ![parts.scheme isEqualToString:@"https"] || ![parts.host isEqualToString:@"raw.githubusercontent.com"] || parts.port || parts.user.length || parts.password.length || parts.query.length || parts.fragment.length) return NO;
  NSString *prefix=[NSURL URLWithString:NativeContentStorePrefix].path;
  return [parts.path hasPrefix:prefix ?: @"/"];
}

- (BOOL)startDownloadWithProgress:(NativeContentStoreProgressHandler)progress completion:(NativeContentStoreCompletionHandler)completion error:(NSError * _Nullable * _Nullable)error {
  __block BOOL started=NO;
  __block NSError *localError=nil;
  dispatch_sync(self.stateQueue,^{
    if (!self.sourceProvenanceVerified || !self.downloadEnabled || !self.completeContent || !self.runtimeParityVerified || self.blockerCount!=0) {
      [self setCurrentStatus:NativeContentStoreStatusPartial authorized:NO];
      localError=NativeContentStoreMakeError(NativeContentStoreErrorIncomplete,@"固定GitHub提交的文件身份已验证；但当前live内容差异、runtime parity、媒体远程授权或完整传输授权仍未通过，因此不发起网络请求。");
      return;
    }
    if (self.downloadInProgress) {
      localError=NativeContentStoreMakeError(NativeContentStoreErrorState,@"A content download is already in progress.");
      return;
    }
    if (![self ensureDirectoryAtURL:self.contentRoot error:&localError]) return;
    NSURL *stagingParent=[self.contentRoot URLByAppendingPathComponent:@"Staging" isDirectory:YES];
    if (![self ensureDirectoryAtURL:stagingParent error:&localError]) return;
    NSURL *stage=[self stagingURL];
    if (![self ensureDirectoryAtURL:stage error:&localError]) return;
    self.completedBytes=0;
    [self.verifiedPaths removeAllObjects];
    [self.pendingEntries removeAllObjects];
    [self.activeEntries removeAllObjects];
    for (NSDictionary *entry in self.files) {
      NSURL *destination=[self fileURLForEntry:entry underRoot:stage createParents:NO error:nil];
      if (destination && [self fileAtURL:destination matchesEntry:entry error:nil]) {
        [self.verifiedPaths addObject:entry[@"path"]];
        self.completedBytes+=[entry[@"bytes"] unsignedLongLongValue];
      } else {
        [self.pendingEntries addObject:entry];
      }
    }
    NSDictionary *filesystem=[NSFileManager.defaultManager attributesOfFileSystemForPath:stage.path error:&localError];
    NSNumber *freeValue=filesystem[NSFileSystemFreeSize];
    if (!freeValue || ![freeValue isKindOfClass:NSNumber.class] || self.completedBytes>self.totalBytes) {
      localError=localError ?: NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Available filesystem capacity could not be verified.");
      return;
    }
    uint64_t freeBytes=freeValue.unsignedLongLongValue;
    uint64_t remainingBytes=self.totalBytes-self.completedBytes;
    uint64_t safetyMargin=32ULL*1024ULL*1024ULL;
    if (freeBytes<remainingBytes || freeBytes-remainingBytes<safetyMargin) {
      localError=NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Not enough free space for the verified content plus a 32 MiB safety margin.");
      return;
    }
    self.progressHandler=progress;
    self.completionHandler=completion;
    self.downloadInProgress=YES;
    self.terminal=NO;
    [self setCurrentStatus:NativeContentStoreStatusStaging authorized:NO];
    [self emitProgress];
    NSURLSessionConfiguration *configuration=NSURLSessionConfiguration.ephemeralSessionConfiguration;
    configuration.HTTPMaximumConnectionsPerHost=NativeContentStoreConcurrency;
    configuration.URLCache=nil;
    configuration.HTTPCookieStorage=nil;
    configuration.requestCachePolicy=NSURLRequestReloadIgnoringLocalCacheData;
    NSOperationQueue *delegateQueue=[NSOperationQueue new];
    delegateQueue.maxConcurrentOperationCount=NativeContentStoreConcurrency;
    self.session=[NSURLSession sessionWithConfiguration:configuration delegate:self delegateQueue:delegateQueue];
    [self setCurrentStatus:NativeContentStoreStatusDownloading authorized:NO];
    [self emitProgress];
    [self pumpDownloads];
    started=YES;
  });
  if (!started) NativeContentStoreSetError(error,localError ?: NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Unable to prepare the staging revision."));
  return started;
}

- (void)pumpDownloads {
  while (!self.terminal && self.activeEntries.count<NativeContentStoreConcurrency && self.pendingEntries.count>0) {
    NSDictionary *entry=self.pendingEntries.firstObject;
    [self.pendingEntries removeObjectAtIndex:0];
    NSString *absolute=[NativeContentStorePrefix stringByAppendingString:entry[@"path"]];
    NSURL *url=[NSURL URLWithString:absolute];
    if (!url || ![self downloadURLIsPinned:url]) {
      [self failDownload:NativeContentStoreMakeError(NativeContentStoreErrorPath,@"A generated download URL failed the pinned HTTPS policy.")];
      return;
    }
    NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:120.0];
    request.HTTPMethod=@"GET";
    NSURLSessionDownloadTask *task=[self.session downloadTaskWithRequest:request];
    self.activeEntries[@(task.taskIdentifier)]=entry;
    [task resume];
  }
  if (!self.terminal && self.activeEntries.count==0 && self.pendingEntries.count==0) [self finishStaging];
}

- (void)failDownload:(NSError *)error {
  if (self.terminal) return;
  [self cancelActiveTasks];
  [self.activeEntries removeAllObjects];
  [self.pendingEntries removeAllObjects];
  [self finishWithStatus:NativeContentStoreStatusFailed error:error];
}

- (void)cancelActiveTasks {
  NSURLSession *session=self.session;
  if (!session) return;
  [session getTasksWithCompletionHandler:^(NSArray<NSURLSessionDataTask *> *dataTasks, NSArray<NSURLSessionUploadTask *> *uploadTasks, NSArray<NSURLSessionDownloadTask *> *downloadTasks) {
    (void)dataTasks;
    (void)uploadTasks;
    for (NSURLSessionDownloadTask *task in downloadTasks) [task cancel];
  }];
}

- (void)finishStaging {
  if (self.terminal) return;
  [self setCurrentStatus:NativeContentStoreStatusVerifying authorized:NO];
  [self emitProgress];
  NSError *verifyError=nil;
  NSURL *stage=[self stagingURL];
  if (![self verifyAllFilesAtRoot:stage error:&verifyError] || ![self writeReceiptAtRoot:stage error:&verifyError]) {
    [self finishWithStatus:NativeContentStoreStatusFailed error:verifyError ?: NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Staged content verification failed.")];
    return;
  }
  NativeContentStoreStatus finalStatus=self.completeContent && self.runtimeParityVerified && self.blockerCount==0 ? NativeContentStoreStatusStaging : NativeContentStoreStatusPartial;
  [self finishWithStatus:finalStatus error:nil];
}

- (void)finishWithStatus:(NativeContentStoreStatus)status error:(NSError *)error {
  if (self.terminal) return;
  self.terminal=YES;
  self.downloadInProgress=NO;
  [self setCurrentStatus:status authorized:NO];
  [self emitProgress];
  NativeContentStoreCompletionHandler callback=[self.completionHandler copy];
  self.progressHandler=nil;
  self.completionHandler=nil;
  if (status==NativeContentStoreStatusFailed || status==NativeContentStoreStatusCancelled) [self.session invalidateAndCancel];
  else [self.session finishTasksAndInvalidate];
  self.session=nil;
  if (callback) dispatch_async(dispatch_get_main_queue(),^{ callback(status,error); });
}

- (void)cancelDownload {
  dispatch_async(self.stateQueue,^{
    if (!self.downloadInProgress || self.terminal) return;
    [self cancelActiveTasks];
    [self.activeEntries removeAllObjects];
    [self.pendingEntries removeAllObjects];
    [self finishWithStatus:NativeContentStoreStatusCancelled error:NativeContentStoreMakeError(NativeContentStoreErrorState,@"The content download was cancelled; verified staging files were retained.")];
  });
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request completionHandler:(void (^)(NSURLRequest * _Nullable))completionHandler {
  (void)session;
  (void)response;
  NSURL *original=task.originalRequest.URL;
  NSURL *redirect=request.URL;
  BOOL allowed=original && redirect && [self downloadURLIsPinned:redirect] && [redirect.absoluteString isEqualToString:original.absoluteString];
  completionHandler(allowed ? request : nil);
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask didWriteData:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
  (void)session;
  (void)downloadTask;
  (void)bytesWritten;
  (void)totalBytesWritten;
  (void)totalBytesExpectedToWrite;
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)downloadTask didFinishDownloadingToURL:(NSURL *)location {
  (void)session;
  dispatch_sync(self.stateQueue,^{
    if (self.terminal) return;
    NSNumber *identifier=@(downloadTask.taskIdentifier);
    NSDictionary *entry=self.activeEntries[identifier];
    NSHTTPURLResponse *response=(NSHTTPURLResponse *)downloadTask.response;
    if (!entry || ![response isKindOfClass:NSHTTPURLResponse.class] || response.statusCode!=200 || ![self downloadURLIsPinned:response.URL]) {
      [self failDownload:NativeContentStoreMakeError(NativeContentStoreErrorNetwork,@"A pinned content request did not return HTTP 200 from the approved HTTPS origin.")];
      return;
    }
    NSError *fileError=nil;
    NSURL *stage=[self stagingURL];
    NSURL *destination=[self fileURLForEntry:entry underRoot:stage createParents:YES error:&fileError];
    if (!destination || ![self fileAtURL:location matchesEntry:entry error:&fileError]) {
      [self failDownload:fileError ?: NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"A downloaded file failed expected-size or SHA-256 verification.")];
      return;
    }
    NSURL *temporary=[[destination URLByDeletingLastPathComponent] URLByAppendingPathComponent:[NSString stringWithFormat:@".native-content-%lu.tmp",(unsigned long)downloadTask.taskIdentifier] isDirectory:NO];
    NSFileManager *manager=NSFileManager.defaultManager;
    if ([manager fileExistsAtPath:temporary.path]) [manager removeItemAtURL:temporary error:nil];
    if (![manager copyItemAtURL:location toURL:temporary error:&fileError] || ![self fileAtURL:temporary matchesEntry:entry error:&fileError]) {
      if ([manager fileExistsAtPath:temporary.path]) [manager removeItemAtURL:temporary error:nil];
      [self failDownload:fileError ?: NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"The staged copy failed size or hash verification.")];
      return;
    }
    if ([manager fileExistsAtPath:destination.path] && ![manager removeItemAtURL:destination error:&fileError]) {
      [manager removeItemAtURL:temporary error:nil];
      [self failDownload:fileError ?: NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Unable to replace an invalid staging file.")];
      return;
    }
    if (![manager moveItemAtURL:temporary toURL:destination error:&fileError]) {
      [manager removeItemAtURL:temporary error:nil];
      [self failDownload:fileError ?: NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Unable to atomically place a verified staging file.")];
      return;
    }
    [self.activeEntries removeObjectForKey:identifier];
    NSString *path=entry[@"path"];
    if (![self.verifiedPaths containsObject:path]) {
      [self.verifiedPaths addObject:path];
      self.completedBytes+=[entry[@"bytes"] unsignedLongLongValue];
    }
    [self emitProgress];
    [self pumpDownloads];
  });
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
  (void)session;
  if (!error) return;
  dispatch_async(self.stateQueue,^{
    if (self.terminal || !self.activeEntries[@(task.taskIdentifier)]) return;
    [self failDownload:error];
  });
}

- (NativeContentStoreStatus)checkInstalledContent:(NSError * _Nullable * _Nullable)error {
  __block NativeContentStoreStatus result=NativeContentStoreStatusMissing;
  __block NSError *localError=nil;
  dispatch_sync(self.stateQueue,^{
    self.installedContentRootURL=nil;
    [self setCurrentStatus:NativeContentStoreStatusChecking authorized:NO];
    if (self.downloadInProgress) {
      result=self.status;
      localError=NativeContentStoreMakeError(NativeContentStoreErrorState,@"Installed content cannot be checked during a download.");
      return;
    }
    if (!self.sourceProvenanceVerified || !self.completeContent || !self.runtimeParityVerified || self.blockerCount!=0) {
      BOOL staged=[NSFileManager.defaultManager fileExistsAtPath:[self stagingURL].path];
      result=staged ? NativeContentStoreStatusPartial : NativeContentStoreStatusMissing;
      [self setCurrentStatus:result authorized:NO];
      return;
    }
    struct stat activeStatus;
    if (lstat(self.activeRecordURL.fileSystemRepresentation,&activeStatus)!=0) {
      if (errno==ENOENT) {
        result=NativeContentStoreStatusMissing;
        [self setCurrentStatus:result authorized:NO];
        return;
      }
      result=NativeContentStoreStatusFailed;
      localError=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"The active content record cannot be inspected without following links.");
      [self setCurrentStatus:result authorized:NO];
      return;
    }
    if (!S_ISREG(activeStatus.st_mode) || activeStatus.st_size<0 || (uint64_t)activeStatus.st_size>65536) {
      result=NativeContentStoreStatusFailed;
      localError=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"The active content record is a symlink or not a regular file.");
      [self setCurrentStatus:result authorized:NO];
      return;
    }
    NSData *recordData=[NSData dataWithContentsOfURL:self.activeRecordURL options:NSDataReadingMappedIfSafe error:&localError];
    if (!recordData) {
      result=NativeContentStoreStatusMissing;
      [self setCurrentStatus:result authorized:NO];
      return;
    }
    id object=[NSJSONSerialization JSONObjectWithData:recordData options:0 error:&localError];
    if (![object isKindOfClass:NSDictionary.class] || !NativeContentStoreHasKeys(object,@[@"schemaVersion",@"revision",@"manifestSHA256",@"contentSHA256"])) {
      result=NativeContentStoreStatusFailed;
      localError=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"The active content record is malformed.");
      [self setCurrentStatus:result authorized:NO];
      return;
    }
    NSDictionary *record=object;
    uint64_t schema=0;
    if (!NativeContentStoreUnsignedInteger(record[@"schemaVersion"],&schema) || schema!=1 || ![record[@"revision"] isEqual:self.revision] || ![record[@"manifestSHA256"] isEqual:self.manifestSHA256] || ![record[@"contentSHA256"] isEqual:self.contentSHA256]) {
      result=NativeContentStoreStatusMissing;
      [self setCurrentStatus:result authorized:NO];
      return;
    }
    NSURL *version=[[self versionsURL] URLByAppendingPathComponent:self.revision isDirectory:YES];
    if (![self receiptAtRoot:version error:&localError] || ![self verifyAllFilesAtRoot:version error:&localError]) {
      result=NativeContentStoreStatusFailed;
      [self setCurrentStatus:result authorized:NO];
      return;
    }
    result=NativeContentStoreStatusOfflineReady;
    self.installedContentRootURL=version;
    [self setCurrentStatus:result authorized:YES];
  });
  if (localError) NativeContentStoreSetError(error,localError);
  return result;
}

- (BOOL)activateStagedContent:(NSError * _Nullable * _Nullable)error {
  __block BOOL activated=NO;
  __block NSError *localError=nil;
  dispatch_sync(self.stateQueue,^{
    if (self.downloadInProgress) {
      localError=NativeContentStoreMakeError(NativeContentStoreErrorState,@"Content cannot be activated while a download is running.");
      return;
    }
    if (!self.sourceProvenanceVerified || !self.completeContent || !self.runtimeParityVerified || self.blockerCount!=0) {
      [self setCurrentStatus:NativeContentStoreStatusPartial authorized:NO];
      localError=NativeContentStoreMakeError(NativeContentStoreErrorIncomplete,@"The source snapshot is unverified or the manifest is incomplete/blocked; this revision cannot be activated or launched.");
      return;
    }
    [self setCurrentStatus:NativeContentStoreStatusVerifying authorized:NO];
    NSURL *stage=[self stagingURL];
    if (![self receiptAtRoot:stage error:&localError] || ![self verifyAllFilesAtRoot:stage error:&localError]) {
      [self setCurrentStatus:NativeContentStoreStatusFailed authorized:NO];
      if (!localError) localError=NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"Staged content is not complete and verified.");
      return;
    }
    if (![self ensureDirectoryAtURL:self.contentRoot error:&localError] || ![self ensureDirectoryAtURL:self.versionsURL error:&localError]) {
      [self setCurrentStatus:NativeContentStoreStatusFailed authorized:NO];
      return;
    }
    NSURL *version=[self.versionsURL URLByAppendingPathComponent:self.revision isDirectory:YES];
    NSFileManager *manager=NSFileManager.defaultManager;
    if ([manager fileExistsAtPath:version.path]) {
      NSError *existingError=nil;
      if (![self receiptAtRoot:version error:&existingError] || ![self verifyAllFilesAtRoot:version error:&existingError]) {
        [self setCurrentStatus:NativeContentStoreStatusFailed authorized:NO];
        localError=existingError ?: NativeContentStoreMakeError(NativeContentStoreErrorIntegrity,@"A version directory with this revision is not verified.");
        return;
      }
    } else if (![manager moveItemAtURL:stage toURL:version error:&localError]) {
      [self setCurrentStatus:NativeContentStoreStatusFailed authorized:NO];
      return;
    }
    NSData *previous=[NSData dataWithContentsOfURL:self.activeRecordURL options:NSDataReadingMappedIfSafe error:nil];
    NSDictionary *record=@{@"schemaVersion":@1,@"revision":self.revision,@"manifestSHA256":self.manifestSHA256,@"contentSHA256":self.contentSHA256};
    NSData *recordData=[NSJSONSerialization dataWithJSONObject:record options:NSJSONWritingSortedKeys error:&localError];
    if (!recordData || ![recordData writeToURL:self.activeRecordURL options:NSDataWritingAtomic error:&localError]) {
      [self setCurrentStatus:NativeContentStoreStatusRollingBack authorized:NO];
      NSData *current=[NSData dataWithContentsOfURL:self.activeRecordURL options:NSDataReadingMappedIfSafe error:nil];
      id currentObject=current ? [NSJSONSerialization JSONObjectWithData:current options:0 error:nil] : nil;
      BOOL pointsToNew=[currentObject isKindOfClass:NSDictionary.class] && [currentObject[@"revision"] isEqual:self.revision];
      if (previous) [previous writeToURL:self.activeRecordURL options:NSDataWritingAtomic error:nil];
      else if (pointsToNew) [manager removeItemAtURL:self.activeRecordURL error:nil];
      [self setCurrentStatus:NativeContentStoreStatusFailed authorized:NO];
      if (!localError) localError=NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Activation failed and the previous active revision was preserved.");
      return;
    }
    activated=YES;
    self.installedContentRootURL=version;
    [self setCurrentStatus:NativeContentStoreStatusReady authorized:YES];
  });
  if (!activated) NativeContentStoreSetError(error,localError ?: NativeContentStoreMakeError(NativeContentStoreErrorState,@"Staged content could not be activated."));
  return activated;
}

- (BOOL)discardStagingRevision:(NSError * _Nullable * _Nullable)error {
  __block BOOL discarded=NO;
  __block NSError *localError=nil;
  dispatch_sync(self.stateQueue,^{
    if (self.downloadInProgress) {
      localError=NativeContentStoreMakeError(NativeContentStoreErrorState,@"Staging cannot be discarded while a download is running.");
      return;
    }
    id record=[NSJSONSerialization JSONObjectWithData:[NSData dataWithContentsOfURL:self.activeRecordURL options:NSDataReadingMappedIfSafe error:nil] ?: [NSData data] options:0 error:nil];
    if ([record isKindOfClass:NSDictionary.class] && [record[@"revision"] isEqual:self.revision]) {
      localError=NativeContentStoreMakeError(NativeContentStoreErrorState,@"The active revision is never deleted by staging cleanup.");
      return;
    }
    NSURL *stage=[self stagingURL];
    struct stat stageStatus;
    if (lstat(stage.fileSystemRepresentation,&stageStatus)!=0) {
      if (errno==ENOENT) { discarded=YES; return; }
      localError=NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Unable to inspect the staging path without following links.");
      return;
    }
    if (!S_ISDIR(stageStatus.st_mode)) {
      localError=NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"The staging revision path is a symlink or not a directory.");
      return;
    }
    discarded=[NSFileManager.defaultManager removeItemAtURL:stage error:&localError];
  });
  if (!discarded) NativeContentStoreSetError(error,localError ?: NativeContentStoreMakeError(NativeContentStoreErrorStorage,@"Unable to discard this staging revision."));
  return discarded;
}

@end

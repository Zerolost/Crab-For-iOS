#import <Foundation/Foundation.h>
#import "../App/Sources/NativeContentStore.h"
#include <stdlib.h>
#include <string.h>

static void require(BOOL condition, NSString *message) {
  if (!condition) {
    NSLog(@"FAIL: %@",message);
    exit(1);
  }
}

static NSURL *makeManifestBundle(BOOL tamperFileSet) {
  NSString *templatePath=[NSTemporaryDirectory() stringByAppendingPathComponent:@"NativeContentStoreTests.XXXXXX"];
  char *buffer=strdup(templatePath.fileSystemRepresentation);
  require(buffer!=NULL,@"temporary bundle path allocation");
  char *created=mkdtemp(buffer);
  require(created!=NULL,@"temporary bundle directory creation");
  NSString *area=[NSString stringWithUTF8String:created];
  free(buffer);
  NSString *root=[area stringByAppendingPathComponent:@"Fixture.bundle"];
  NSError *directoryError=nil;
  require([[NSFileManager defaultManager] createDirectoryAtPath:root withIntermediateDirectories:NO attributes:nil error:&directoryError],@"create fixture bundle directory");
  NSDictionary *info=@{
    @"CFBundleIdentifier":@"local.cubk.NativeContentStoreTests.fixture",
    @"CFBundleName":@"NativeContentStoreTests",
    @"CFBundlePackageType":@"BNDL",
    @"CFBundleVersion":@"1",
    @"CFBundleShortVersionString":@"1"
  };
  NSError *error=nil;
  NSData *infoData=[NSPropertyListSerialization dataWithPropertyList:info format:NSPropertyListXMLFormat_v1_0 options:0 error:&error];
  require(infoData!=nil,@"bundle Info.plist serialization");
  require([infoData writeToFile:[root stringByAppendingPathComponent:@"Info.plist"] options:NSDataWritingAtomic error:&error],@"bundle Info.plist write");
  NSString *manifest=[NSProcessInfo.processInfo.environment[@"CRAB_MANIFEST"] copy];
  require(manifest.length>0 && [[NSFileManager defaultManager] fileExistsAtPath:manifest],@"manifest fixture source path");
  NSString *bundledManifest=[root stringByAppendingPathComponent:@"native-content-manifest.json"];
  require([[NSFileManager defaultManager] copyItemAtPath:manifest toPath:bundledManifest error:&error],@"bundle manifest fixture copy");
  if (tamperFileSet) {
    NSData *sourceData=[NSData dataWithContentsOfURL:[NSURL fileURLWithPath:bundledManifest] options:0 error:&error];
    NSMutableDictionary *object=[NSJSONSerialization JSONObjectWithData:sourceData options:NSJSONReadingMutableContainers error:&error];
    NSMutableDictionary *first=[object[@"files"][0] mutableCopy];
    NSMutableString *changed=[first[@"sha256"] mutableCopy];
    [changed replaceCharactersInRange:NSMakeRange(0,1) withString:[changed characterAtIndex:0]=='0' ? @"1" : @"0"];
    first[@"sha256"]=changed;
    object[@"files"][0]=first;
    NSData *modified=[NSJSONSerialization dataWithJSONObject:object options:NSJSONWritingSortedKeys error:&error];
    require(modified!=nil && [modified writeToFile:bundledManifest options:NSDataWritingAtomic error:&error],@"write tampered file-set fixture");
  }
  return [NSURL fileURLWithPath:root isDirectory:YES];
}

int main(void) {
  @autoreleasepool {
    NSURL *bundleURL=makeManifestBundle(NO);
    NSBundle *bundle=[NSBundle bundleWithURL:bundleURL];
    require(bundle!=nil,@"manifest fixture bundle loads");
    NSError *error=nil;
    NativeContentStore *store=[[NativeContentStore alloc] initWithBundle:bundle error:&error];
    if (store==nil || error!=nil) NSLog(@"NativeContentStore init error: %@",error);
    require(store!=nil && error==nil,@"strict content manifest validates");
    require(store.completionBlockers.count>=4,@"all release blockers are exposed to launcher");
    require(!store.isLaunchAuthorized,@"unverified content cannot be launched");
    NativeContentStoreStatus status=[store checkInstalledContent:&error];
    require(!store.isLaunchAuthorized && status!=NativeContentStoreStatusReady && status!=NativeContentStoreStatusOfflineReady,@"old or absent content cannot enter native runtime");
    error=nil;
    BOOL started=[store startDownloadWithProgress:nil completion:nil error:&error];
    require(!started && error!=nil,@"unauthorized incomplete payload cannot start any network task");
    error=nil;
    require(![store activateStagedContent:&error] && error!=nil,@"incomplete payload cannot activate");
    NSURL *tamperedBundleURL=makeManifestBundle(YES);
    NSBundle *tamperedBundle=[NSBundle bundleWithURL:tamperedBundleURL];
    NSError *tamperedError=nil;
    NativeContentStore *tamperedStore=[[NativeContentStore alloc] initWithBundle:tamperedBundle error:&tamperedError];
    require(tamperedStore==nil && tamperedError!=nil,@"file-set digest binds every file hash");
    NSLog(@"NativeContentStore fixture tests passed without network access");
  }
  return 0;
}

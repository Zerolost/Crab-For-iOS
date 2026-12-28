#import <Foundation/Foundation.h>
#import "../App/Sources/NativeOriginalContent.h"
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static void require(BOOL condition, NSString *message) {
  if (!condition) {
    NSLog(@"FAIL: %@",message);
    exit(1);
  }
}

static NSDictionary *samplePackIndex(void) {
  NSArray *pack=@[@"abcdef0123.pak",@123,@[@"assets/a.bin"]];
  return @{@"key":@"local-fixture",@"hosts":@[@"https://fixture.invalid/"],@"ports":@[@443],@"packs":@[pack,pack],@"scenes":@{@"1":@[@"abcdef0123.pak"]}};
}

static NSString *makeFixtureArea(void) {
  NSString *templatePath=[NSTemporaryDirectory() stringByAppendingPathComponent:@"NativeOriginalContentTests.XXXXXX"];
  char *buffer=strdup(templatePath.fileSystemRepresentation);
  require(buffer!=NULL,@"temporary path allocation");
  char *created=mkdtemp(buffer);
  require(created!=NULL,@"temporary fixture directory creation");
  NSString *area=[NSString stringWithUTF8String:created];
  free(buffer);
  return area;
}

static BOOL writeJSON(id object, NSString *root, NSString *relativePath) {
  NSError *error=nil;
  NSData *data=[NSJSONSerialization dataWithJSONObject:object options:0 error:&error];
  if (!data) return NO;
  NSString *path=[root stringByAppendingPathComponent:relativePath];
  NSString *directory=[path stringByDeletingLastPathComponent];
  if (![[NSFileManager defaultManager] createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:&error]) return NO;
  return [data writeToFile:path options:NSDataWritingAtomic error:&error];
}

static NSString *createFixture(void) {
  NSString *area=makeFixtureArea();
  NSString *root=[area stringByAppendingPathComponent:@"installed-content"];
  NSDictionary *tables=@{
    @"reference/cards.json":@{@"card-a":@{@"id":@"card-a",@"name":@"A"}},
    @"reference/crabs.json":@{@"crab-a":@{@"id":@"crab-a",@"name":@"Crab"}},
    @"reference/scenes.json":@[
      @{@"id":@"shared-scene",@"path":@"v.one"},
      @{@"id":@"shared-scene",@"path":@"me.one"}
    ],
    @"reference/achievements.json":@{@"award-a":@{@"id":@"award-a",@"name":@"Award"}},
    @"reference/strings.json":@{@"title":@"Fixture"},
    @"reference/flags.json":@{@"labels":@{},@"usage":@[]},
    @"original/packs/index-ffb0a4d1a1.json":samplePackIndex()
  };
  for (NSString *path in tables) require(writeJSON(tables[path],root,path),[NSString stringWithFormat:@"fixture write %@",path]);
  return area;
}

static NSString *contentRootInArea(NSString *area) {
  return [area stringByAppendingPathComponent:@"installed-content"];
}

static void removeArea(NSString *area) {
  [[NSFileManager defaultManager] removeItemAtPath:area error:nil];
}

static void requireRejected(NSString *root, NSString *message) {
  NSError *error=nil;
  NativeOriginalContent *content=[[NativeOriginalContent alloc] initWithVerifiedInstalledContentRootURL:[NSURL fileURLWithPath:root isDirectory:YES] error:&error];
  require(content==nil && error!=nil,message);
}

static void testSuccessfulFixture(void) {
  NSString *area=createFixture();
  NSError *error=nil;
  NativeOriginalContent *content=[[NativeOriginalContent alloc] initWithVerifiedInstalledContentRootURL:[NSURL fileURLWithPath:contentRootInArea(area) isDirectory:YES] error:&error];
  require(content!=nil && error==nil,@"complete fixture loads");
  require([content.cards[@"card-a"][@"id"] isEqual:@"card-a"],@"cards property");
  require([content.crabs[@"crab-a"][@"id"] isEqual:@"crab-a"],@"crabs property");
  require(content.scenes.count==2 && [content.scenes[0][@"id"] isEqual:content.scenes[1][@"id"]],@"intentional repeated scene id with distinct paths loads");
  require([content.achievements[@"award-a"][@"id"] isEqual:@"award-a"],@"achievements property");
  require([content.strings[@"title"] isEqual:@"Fixture"] && content.flags[@"labels"]!=nil,@"strings and flags properties");
  require([content.packIndex[@"packs"] count]==2,@"exact repeated pack record is retained");
  removeArea(area);
}

static void testMissingFileRejected(void) {
  NSString *area=createFixture();
  NSString *path=[contentRootInArea(area) stringByAppendingPathComponent:@"reference/flags.json"];
  NSError *error=nil;
  require([[NSFileManager defaultManager] removeItemAtPath:path error:&error],@"remove fixture flags file");
  requireRejected(contentRootInArea(area),@"missing required table rejected");
  removeArea(area);
}

static void testMalformedJSONRejected(void) {
  NSString *area=createFixture();
  NSString *path=[contentRootInArea(area) stringByAppendingPathComponent:@"reference/strings.json"];
  require([@"{invalid" writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil],@"write malformed JSON fixture");
  requireRejected(contentRootInArea(area),@"malformed JSON rejected");
  removeArea(area);
}

static void testDuplicateCatalogIDsRejected(void) {
  NSString *area=createFixture();
  NSString *root=contentRootInArea(area);
  NSDictionary *duplicate=@{@"first":@{@"id":@"same"},@"second":@{@"id":@"same"}};
  require(writeJSON(duplicate,root,@"reference/cards.json"),@"write duplicate identifier fixture");
  requireRejected(root,@"duplicate card identifiers rejected");
  removeArea(area);
}

static void testConflictingDuplicatePackRejected(void) {
  NSString *area=createFixture();
  NSString *root=contentRootInArea(area);
  NSArray *packs=@[
    @[@"abcdef0123.pak",@123,@[@"assets/a.bin"]],
    @[@"abcdef0123.pak",@124,@[@"assets/a.bin"]]
  ];
  NSDictionary *index=@{@"key":@"local-fixture",@"hosts":@[@"https://fixture.invalid/"],@"ports":@[@443],@"packs":packs,@"scenes":@{@"1":@[@"abcdef0123.pak"]}};
  require(writeJSON(index,root,@"original/packs/index-ffb0a4d1a1.json"),@"write conflicting pack fixture");
  requireRejected(root,@"conflicting duplicate pack metadata rejected");
  removeArea(area);
}

static void testSymlinkRejected(void) {
  NSString *area=createFixture();
  NSString *root=contentRootInArea(area);
  NSString *outside=[area stringByAppendingPathComponent:@"outside.json"];
  NSString *target=[root stringByAppendingPathComponent:@"reference/flags.json"];
  require([@"{}" writeToFile:outside atomically:YES encoding:NSUTF8StringEncoding error:nil],@"write symlink target");
  require([[NSFileManager defaultManager] removeItemAtPath:target error:nil],@"remove flags fixture");
  require(symlink(outside.fileSystemRepresentation,target.fileSystemRepresentation)==0,@"create table symlink");
  requireRejected(root,@"symlink table rejected");
  removeArea(area);
}

static void testNonRegularFileRejected(void) {
  NSString *area=createFixture();
  NSString *root=contentRootInArea(area);
  NSString *target=[root stringByAppendingPathComponent:@"reference/flags.json"];
  require([[NSFileManager defaultManager] removeItemAtPath:target error:nil],@"remove flags fixture before FIFO");
  require(mkfifo(target.fileSystemRepresentation,0600)==0,@"create nonregular table fixture");
  requireRejected(root,@"nonregular table rejected");
  removeArea(area);
}

static void testUnsafePackPathRejected(void) {
  NSString *area=createFixture();
  NSString *root=contentRootInArea(area);
  NSDictionary *index=@{@"key":@"local-fixture",@"hosts":@[@"https://fixture.invalid/"],@"ports":@[@443],@"packs":@[@[@"abcdef0123.pak",@123,@[@"../outside.bin"]]],@"scenes":@{@"1":@[@"abcdef0123.pak"]}};
  require(writeJSON(index,root,@"original/packs/index-ffb0a4d1a1.json"),@"write unsafe path fixture");
  requireRejected(root,@"path traversal inside pack metadata rejected");
  removeArea(area);
}

static void testUnsupportedTopLevelShapeRejected(void) {
  NSString *area=createFixture();
  NSString *root=contentRootInArea(area);
  require(writeJSON(@{@"not":@"an array"},root,@"reference/scenes.json"),@"write unsupported shape fixture");
  requireRejected(root,@"unsupported scenes top-level shape rejected");
  removeArea(area);
}

int main(void) {
  @autoreleasepool {
    testSuccessfulFixture();
    testMissingFileRejected();
    testMalformedJSONRejected();
    testDuplicateCatalogIDsRejected();
    testConflictingDuplicatePackRejected();
    testSymlinkRejected();
    testNonRegularFileRejected();
    testUnsafePackPathRejected();
    testUnsupportedTopLevelShapeRejected();
    NSLog(@"NativeOriginalContent fixture tests passed");
  }
  return 0;
}

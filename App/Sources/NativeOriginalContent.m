#import "NativeOriginalContent.h"
#import <CoreFoundation/CoreFoundation.h>
#import <errno.h>
#import <fcntl.h>
#import <limits.h>
#import <math.h>
#import <sys/stat.h>
#import <stdint.h>
#import <string.h>
#import <unistd.h>

static NSString * const NativeOriginalContentErrorDomain = @"NativeOriginalContentErrorDomain";
static NSUInteger const NativeOriginalContentMaximumJSONBytes = 16777216;

typedef NS_ENUM(NSInteger, NativeOriginalContentErrorCode) {
  NativeOriginalContentErrorRoot = 1,
  NativeOriginalContentErrorPath,
  NativeOriginalContentErrorFile,
  NativeOriginalContentErrorJSON,
  NativeOriginalContentErrorShape,
  NativeOriginalContentErrorDuplicateID,
  NativeOriginalContentErrorDuplicatePack
};

static NSError *NativeOriginalContentMakeError(NativeOriginalContentErrorCode code, NSString *message) {
  return [NSError errorWithDomain:NativeOriginalContentErrorDomain code:code userInfo:@{NSLocalizedDescriptionKey:message}];
}

static void NativeOriginalContentSetError(NSError * _Nullable * _Nullable output, NSError *value) {
  if (output) *output=value;
}

static BOOL NativeOriginalContentIsSafeRelativePath(NSString *path) {
  if (![path isKindOfClass:NSString.class] || path.length==0 || [path hasPrefix:@"/"] || [path containsString:@"\\"] || [path containsString:@"%"] || [path containsString:@"?"] || [path containsString:@"#"]) return NO;
  NSArray<NSString *> *components=[path componentsSeparatedByString:@"/"];
  for (NSString *component in components) {
    if (component.length==0 || [component isEqualToString:@"."] || [component isEqualToString:@".."]) return NO;
    for (NSUInteger index=0;index<component.length;index++) {
      unichar character=[component characterAtIndex:index];
      if (character<0x20 || character==0x7f) return NO;
    }
  }
  return YES;
}

static BOOL NativeOriginalContentPathIsInsideDirectory(NSString *path, NSString *directory) {
  if ([path isEqualToString:directory]) return YES;
  NSString *prefix=[directory hasSuffix:@"/"] ? directory : [directory stringByAppendingString:@"/"];
  return [path hasPrefix:prefix];
}

static NSData *NativeOriginalContentReadFile(int rootDescriptor, NSString *relativePath, NSError **error) {
  if (!NativeOriginalContentIsSafeRelativePath(relativePath)) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorPath,[NSString stringWithFormat:@"Unsafe content path: %@",relativePath]));
    return nil;
  }
  NSArray<NSString *> *components=[relativePath componentsSeparatedByString:@"/"];
  int parent=dup(rootDescriptor);
  if (parent<0) {
    int saved=errno;
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorFile,[NSString stringWithFormat:@"Unable to access the installed content root: %s",strerror(saved)]));
    return nil;
  }
  int fileDescriptor=-1;
  for (NSUInteger index=0;index<components.count;index++) {
    BOOL finalComponent=index+1==components.count;
    int flags=O_RDONLY|O_CLOEXEC|O_NOFOLLOW;
    if (finalComponent) flags|=O_NONBLOCK;
    else flags|=O_DIRECTORY;
    int next=openat(parent,components[index].fileSystemRepresentation,flags);
    int saved=errno;
    close(parent);
    if (next<0) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorFile,[NSString stringWithFormat:@"Unable to open installed content file %@ without following links: %s",relativePath,strerror(saved)]));
      return nil;
    }
    if (finalComponent) fileDescriptor=next;
    else parent=next;
  }
  struct stat status;
  if (fstat(fileDescriptor,&status)!=0 || !S_ISREG(status.st_mode)) {
    int saved=errno;
    close(fileDescriptor);
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorFile,[NSString stringWithFormat:@"Installed content path is not a regular file: %@ (%s)",relativePath,strerror(saved)]));
    return nil;
  }
  if (status.st_size<0 || (uint64_t)status.st_size>NativeOriginalContentMaximumJSONBytes) {
    close(fileDescriptor);
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorFile,[NSString stringWithFormat:@"Installed content file has an unsupported size: %@",relativePath]));
    return nil;
  }
  NSUInteger length=(NSUInteger)status.st_size;
  NSMutableData *data=[NSMutableData dataWithLength:length];
  NSUInteger offset=0;
  while (offset<length) {
    ssize_t count=read(fileDescriptor,(uint8_t *)data.mutableBytes+offset,length-offset);
    if (count<0 && errno==EINTR) continue;
    if (count<=0) {
      int saved=errno;
      close(fileDescriptor);
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorFile,[NSString stringWithFormat:@"Installed content file changed or could not be read: %@ (%s)",relativePath,strerror(saved)]));
      return nil;
    }
    offset+=(NSUInteger)count;
  }
  uint8_t extra=0;
  ssize_t extraCount;
  do { extraCount=read(fileDescriptor,&extra,1); } while (extraCount<0 && errno==EINTR);
  int saved=errno;
  close(fileDescriptor);
  if (extraCount!=0) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorFile,[NSString stringWithFormat:@"Installed content file changed while reading: %@ (%s)",relativePath,strerror(saved)]));
    return nil;
  }
  return data;
}

static id NativeOriginalContentReadJSON(int rootDescriptor, NSString *relativePath, NSError **error) {
  NSData *data=NativeOriginalContentReadFile(rootDescriptor,relativePath,error);
  if (!data) return nil;
  NSError *parseError=nil;
  id object=[NSJSONSerialization JSONObjectWithData:data options:0 error:&parseError];
  if (!object) {
    NSString *description=parseError.localizedDescription ?: @"JSON parser returned no object.";
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorJSON,[NSString stringWithFormat:@"Malformed JSON at %@: %@",relativePath,description]));
    return nil;
  }
  return object;
}

static BOOL NativeOriginalContentHasExactKeys(NSDictionary *object, NSArray<NSString *> *keys) {
  return object.count==keys.count && [[NSSet setWithArray:object.allKeys] isEqualToSet:[NSSet setWithArray:keys]];
}

static BOOL NativeOriginalContentIsNonemptyString(id value) {
  return [value isKindOfClass:NSString.class] && ((NSString *)value).length>0;
}

static BOOL NativeOriginalContentIsPositiveInteger(id value) {
  if (![value isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)value)==CFBooleanGetTypeID()) return NO;
  double number=[value doubleValue];
  return isfinite(number) && number>0.0 && number<=9007199254740991.0 && floor(number)==number;
}

static BOOL NativeOriginalContentValidateCatalog(id object, NSString *tableName, NSError **error) {
  if (![object isKindOfClass:NSDictionary.class]) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,[NSString stringWithFormat:@"%@ must be a JSON object keyed by record identifier.",tableName]));
    return NO;
  }
  NSMutableSet<NSString *> *identifiers=[NSMutableSet set];
  for (id key in (NSDictionary *)object) {
    id record=((NSDictionary *)object)[key];
    if (![key isKindOfClass:NSString.class] || ![record isKindOfClass:NSDictionary.class]) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,[NSString stringWithFormat:@"%@ contains a non-object record or non-string key.",tableName]));
      return NO;
    }
    id identifier=((NSDictionary *)record)[@"id"];
    if (!NativeOriginalContentIsNonemptyString(identifier)) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,[NSString stringWithFormat:@"%@ contains a record without a nonempty string id.",tableName]));
      return NO;
    }
    if ([identifiers containsObject:identifier]) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorDuplicateID,[NSString stringWithFormat:@"%@ contains duplicate record id %@.",tableName,identifier]));
      return NO;
    }
    [identifiers addObject:identifier];
    if (![key isEqualToString:identifier]) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,[NSString stringWithFormat:@"%@ key %@ does not match its record id %@.",tableName,key,identifier]));
      return NO;
    }
  }
  return YES;
}

static BOOL NativeOriginalContentValidateScenes(id object, NSError **error) {
  if (![object isKindOfClass:NSArray.class]) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"scenes must be a JSON array."));
    return NO;
  }
  NSMutableSet<NSString *> *paths=[NSMutableSet set];
  for (id entry in (NSArray *)object) {
    if (![entry isKindOfClass:NSDictionary.class]) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"scenes must contain JSON objects."));
      return NO;
    }
    id identifier=((NSDictionary *)entry)[@"id"];
    id path=((NSDictionary *)entry)[@"path"];
    if (!NativeOriginalContentIsNonemptyString(identifier) || !NativeOriginalContentIsNonemptyString(path)) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"Each scene must contain nonempty string id and path fields."));
      return NO;
    }
    if ([paths containsObject:path]) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorDuplicateID,[NSString stringWithFormat:@"scenes contains duplicate scene path %@.",path]));
      return NO;
    }
    [paths addObject:path];
  }
  return YES;
}

static BOOL NativeOriginalContentValidateStrings(id object, NSError **error) {
  if (![object isKindOfClass:NSDictionary.class]) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"strings must be a JSON object."));
    return NO;
  }
  for (id key in (NSDictionary *)object) {
    if (![key isKindOfClass:NSString.class] || ![((NSDictionary *)object)[key] isKindOfClass:NSString.class]) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"strings must map string keys to string values."));
      return NO;
    }
  }
  return YES;
}

static BOOL NativeOriginalContentIsSafePackName(id value) {
  if (!NativeOriginalContentIsNonemptyString(value) || !NativeOriginalContentIsSafeRelativePath(value)) return NO;
  NSString *name=value;
  return [name rangeOfString:@"/"].location==NSNotFound && [name hasSuffix:@".pak"] && ![name hasPrefix:@"."];
}

static BOOL NativeOriginalContentValidatePackIndex(id object, NSError **error) {
  if (![object isKindOfClass:NSDictionary.class] || !NativeOriginalContentHasExactKeys(object,@[@"key",@"hosts",@"ports",@"packs",@"scenes"])) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"The pack index must be an object with exactly key, hosts, ports, packs, and scenes."));
    return NO;
  }
  NSDictionary *index=object;
  if (!NativeOriginalContentIsNonemptyString(index[@"key"]) || ![index[@"hosts"] isKindOfClass:NSArray.class] || ![index[@"ports"] isKindOfClass:NSArray.class] || ![index[@"packs"] isKindOfClass:NSArray.class] || ![index[@"scenes"] isKindOfClass:NSDictionary.class]) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"The pack index has unsupported field types."));
    return NO;
  }
  NSArray *hosts=index[@"hosts"];
  NSArray *ports=index[@"ports"];
  NSArray *packs=index[@"packs"];
  NSDictionary *scenes=index[@"scenes"];
  if (hosts.count==0 || ports.count==0 || packs.count==0) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"The pack index host, port, and pack arrays must not be empty."));
    return NO;
  }
  for (id host in hosts) {
    if (!NativeOriginalContentIsNonemptyString(host)) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"The pack index hosts array must contain nonempty strings."));
      return NO;
    }
  }
  NSMutableSet<NSNumber *> *uniquePorts=[NSMutableSet set];
  for (id port in ports) {
    if (!NativeOriginalContentIsPositiveInteger(port) || [port unsignedIntegerValue]>65535 || [uniquePorts containsObject:port]) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"The pack index ports array contains an invalid or duplicate port."));
      return NO;
    }
    [uniquePorts addObject:port];
  }
  NSMutableSet<NSString *> *packNames=[NSMutableSet set];
  NSMutableDictionary<NSString *,NSArray *> *packRecords=[NSMutableDictionary dictionary];
  for (id entry in packs) {
    if (![entry isKindOfClass:NSArray.class] || [entry count]!=3) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"Each pack entry must be a three-element array."));
      return NO;
    }
    id name=entry[0];
    id byteCount=entry[1];
    id paths=entry[2];
    if (!NativeOriginalContentIsSafePackName(name) || !NativeOriginalContentIsPositiveInteger(byteCount) || ![paths isKindOfClass:NSArray.class] || [paths count]==0) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"A pack entry contains an unsafe filename, invalid byte count, or unsupported path list."));
      return NO;
    }
    NSString *foldedName=[name lowercaseString];
    NSArray *prior=packRecords[foldedName];
    if (prior) {
      if (![prior isEqual:entry]) {
        NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorDuplicatePack,[NSString stringWithFormat:@"The pack index contains conflicting records for pack file %@.",name]));
        return NO;
      }
      continue;
    }
    [packNames addObject:foldedName];
    packRecords[foldedName]=entry;
    for (id path in paths) {
      if (![path isKindOfClass:NSString.class] || !NativeOriginalContentIsSafeRelativePath(path)) {
        NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorPath,[NSString stringWithFormat:@"The pack index contains an unsafe internal path in %@.",name]));
        return NO;
      }
    }
  }
  for (id sceneKey in scenes) {
    id references=scenes[sceneKey];
    if (!NativeOriginalContentIsNonemptyString(sceneKey) || ![references isKindOfClass:NSArray.class]) {
      NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"The pack index scenes field must map string keys to arrays."));
      return NO;
    }
    NSMutableSet<NSString *> *scenePacks=[NSMutableSet set];
    for (id name in (NSArray *)references) {
      if (!NativeOriginalContentIsSafePackName(name) || ![packNames containsObject:[name lowercaseString]] || [scenePacks containsObject:[name lowercaseString]]) {
        NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorShape,[NSString stringWithFormat:@"The pack index scene %@ has an invalid, unknown, or repeated pack reference.",sceneKey]));
        return NO;
      }
      [scenePacks addObject:[name lowercaseString]];
    }
  }
  return YES;
}

@implementation NativeOriginalContent

- (nullable instancetype)initWithVerifiedInstalledContentRootURL:(NSURL *)contentRootURL error:(NSError * _Nullable * _Nullable)error {
  if (!contentRootURL.isFileURL || contentRootURL.path.length==0) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorRoot,@"A file URL to the verified installed content root is required."));
    return nil;
  }
  NSString *rootPath=contentRootURL.URLByStandardizingPath.path;
  struct stat rootStatus;
  if (lstat(rootPath.fileSystemRepresentation,&rootStatus)!=0 || !S_ISDIR(rootStatus.st_mode)) {
    int saved=errno;
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorRoot,[NSString stringWithFormat:@"The installed content root must be a real directory, not a link: %s",strerror(saved)]));
    return nil;
  }
  char resolvedRootBuffer[PATH_MAX];
  if (!realpath(rootPath.fileSystemRepresentation,resolvedRootBuffer)) {
    int saved=errno;
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorRoot,[NSString stringWithFormat:@"The installed content root cannot be resolved: %s",strerror(saved)]));
    return nil;
  }
  NSString *resolvedRoot=[NSString stringWithUTF8String:resolvedRootBuffer];
  NSString *bundlePath=NSBundle.mainBundle.bundleURL.URLByResolvingSymlinksInPath.URLByStandardizingPath.path;
  if (bundlePath.length>0 && NativeOriginalContentPathIsInsideDirectory(resolvedRoot,bundlePath)) {
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorRoot,@"Original content must be read from the verified installed content root, not the app bundle."));
    return nil;
  }
  int rootDescriptor=open(resolvedRoot.fileSystemRepresentation,O_RDONLY|O_DIRECTORY|O_CLOEXEC|O_NOFOLLOW);
  if (rootDescriptor<0) {
    int saved=errno;
    NativeOriginalContentSetError(error,NativeOriginalContentMakeError(NativeOriginalContentErrorRoot,[NSString stringWithFormat:@"Unable to open the installed content root: %s",strerror(saved)]));
    return nil;
  }
  NSDictionary<NSString *,NSString *> *paths=@{@"cards":@"reference/cards.json",@"crabs":@"reference/crabs.json",@"scenes":@"reference/scenes.json",@"achievements":@"reference/achievements.json",@"strings":@"reference/strings.json",@"flags":@"reference/flags.json",@"packIndex":@"original/packs/index-ffb0a4d1a1.json"};
  NSMutableDictionary<NSString *,id> *tables=[NSMutableDictionary dictionaryWithCapacity:paths.count];
  for (NSString *tableName in paths) {
    NSError *readError=nil;
    id object=NativeOriginalContentReadJSON(rootDescriptor,paths[tableName],&readError);
    if (!object) {
      close(rootDescriptor);
      NativeOriginalContentSetError(error,readError ?: NativeOriginalContentMakeError(NativeOriginalContentErrorJSON,[NSString stringWithFormat:@"Unable to load %@.",tableName]));
      return nil;
    }
    tables[tableName]=object;
  }
  close(rootDescriptor);
  NSError *validationError=nil;
  if (!NativeOriginalContentValidateCatalog(tables[@"cards"],@"cards",&validationError) || !NativeOriginalContentValidateCatalog(tables[@"crabs"],@"crabs",&validationError) || !NativeOriginalContentValidateScenes(tables[@"scenes"],&validationError) || !NativeOriginalContentValidateCatalog(tables[@"achievements"],@"achievements",&validationError) || !NativeOriginalContentValidateStrings(tables[@"strings"],&validationError) || ![tables[@"flags"] isKindOfClass:NSDictionary.class] || !NativeOriginalContentValidatePackIndex(tables[@"packIndex"],&validationError)) {
    if (!validationError) validationError=NativeOriginalContentMakeError(NativeOriginalContentErrorShape,@"flags must be a JSON object.");
    NativeOriginalContentSetError(error,validationError);
    return nil;
  }
  self=[super init];
  if (!self) return nil;
  _cards=[tables[@"cards"] copy];
  _crabs=[tables[@"crabs"] copy];
  _scenes=[tables[@"scenes"] copy];
  _achievements=[tables[@"achievements"] copy];
  _strings=[tables[@"strings"] copy];
  _flags=[tables[@"flags"] copy];
  _packIndex=[tables[@"packIndex"] copy];
  return self;
}

@end

#import "SpotifyDiskCache.h"
#import <CommonCrypto/CommonDigest.h>
#import <float.h>

@interface SpotifyDiskCache ()
@property (nonatomic, strong) NSURL *directory;
@property (nonatomic, assign) NSUInteger byteLimit;
@end

@implementation SpotifyDiskCache

- (instancetype)initWithDirectoryName:(NSString *)name byteLimit:(NSUInteger)byteLimit {
    self = [super init];
    if (self) {
        NSURL *caches = [NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
        _directory = [caches URLByAppendingPathComponent:name isDirectory:YES];
        _byteLimit = byteLimit;
    }
    return self;
}

- (NSURL *)fileForKey:(NSString *)key {
    NSData *keyData = [key dataUsingEncoding:NSUTF8StringEncoding];
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(keyData.bytes, (CC_LONG)keyData.length, digest);
    NSMutableString *name = [NSMutableString stringWithCapacity:sizeof(digest) * 2];
    for (NSUInteger index = 0; index < sizeof(digest); index++) {
        [name appendFormat:@"%02x", (unsigned int)digest[index]];
    }
    return [self.directory URLByAppendingPathComponent:name];
}

- (NSData *)dataForKey:(NSString *)key age:(NSTimeInterval *)age {
    NSURL *file = [self fileForKey:key];
    if (!file) return nil;
    if (age) {
        NSDate *modified = nil;
        [file getResourceValue:&modified forKey:NSURLContentModificationDateKey error:NULL];
        if (!modified) return nil;
        NSTimeInterval elapsed = -modified.timeIntervalSinceNow;
        *age = elapsed >= 0 ? elapsed : DBL_MAX;
    }
    return [NSData dataWithContentsOfURL:file];
}

- (void)storeData:(NSData *)data forKey:(NSString *)key {
    if (!self.directory || !data.length || data.length > self.byteLimit) return;
    NSFileManager *manager = NSFileManager.defaultManager;
    if (![manager createDirectoryAtURL:self.directory withIntermediateDirectories:YES attributes:nil error:NULL]) return;
    if (![data writeToURL:[self fileForKey:key] options:NSDataWritingAtomic error:NULL]) return;
    [self trimToByteLimit];
}

- (void)trimToByteLimit {
    NSFileManager *manager = NSFileManager.defaultManager;
    NSArray *keys = @[NSURLContentModificationDateKey, NSURLFileSizeKey];
    NSArray<NSURL *> *files = [manager contentsOfDirectoryAtURL:self.directory includingPropertiesForKeys:keys
                                                      options:NSDirectoryEnumerationSkipsHiddenFiles error:NULL];
    NSUInteger total = 0;
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray arrayWithCapacity:files.count];
    for (NSURL *file in files) {
        NSDictionary *values = [file resourceValuesForKeys:keys error:NULL];
        NSNumber *size = values[NSURLFileSizeKey];
        NSDate *modified = values[NSURLContentModificationDateKey];
        if (!size || !modified) continue;
        total += size.unsignedIntegerValue;
        [entries addObject:@{@"file": file, @"size": size, @"modified": modified}];
    }
    if (total <= self.byteLimit) return;
    [entries sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"modified" ascending:YES]]];
    for (NSDictionary *entry in entries) {
        if ([manager removeItemAtURL:entry[@"file"] error:NULL]) total -= [entry[@"size"] unsignedIntegerValue];
        if (total <= self.byteLimit) break;
    }
}

@end

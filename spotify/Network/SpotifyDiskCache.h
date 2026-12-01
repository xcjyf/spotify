#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Call from a background queue. Each cache directory should have one writer.
@interface SpotifyDiskCache : NSObject
- (instancetype)initWithDirectoryName:(NSString *)name byteLimit:(NSUInteger)byteLimit;
- (nullable NSData *)dataForKey:(NSString *)key age:(NSTimeInterval * _Nullable)age;
- (void)storeData:(NSData *)data forKey:(NSString *)key;
@end

NS_ASSUME_NONNULL_END

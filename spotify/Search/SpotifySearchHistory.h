#import <Foundation/Foundation.h>

@class SpotifyMediaItem;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchHistory : NSObject
- (instancetype)initWithAccountIdentifier:(nullable NSString *)identifier;
- (instancetype)initWithStorageKey:(NSString *)key maximumCount:(NSUInteger)limit;
- (NSArray<SpotifyMediaItem *> *)songs;
- (void)recordSong:(SpotifyMediaItem *)song;
- (void)removeSong:(SpotifyMediaItem *)song;
- (void)clear;
@end

NS_ASSUME_NONNULL_END

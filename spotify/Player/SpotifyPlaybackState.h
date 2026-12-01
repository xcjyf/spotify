#import <Foundation/Foundation.h>

@class SpotifyMediaItem;

NS_ASSUME_NONNULL_BEGIN

extern NSNotificationName const SpotifyPlaybackStateDidChangeNotification;
extern NSNotificationName const SpotifyLikedSongsDidChangeNotification;

@interface SpotifyPlaybackState : NSObject
@property (nonatomic, strong, readonly, nullable) SpotifyMediaItem *item;
@property (nonatomic, readonly, getter=isPlaying) BOOL playing;
@property (nonatomic, readonly, getter=isLoading) BOOL loading;
@property (nonatomic, readonly, getter=isPreview) BOOL preview;
@property (nonatomic, readonly) BOOL canSeek;
@property (nonatomic, readonly) NSTimeInterval elapsedTime;
@property (nonatomic, readonly) NSTimeInterval duration;
@property (nonatomic, readonly) float progress;
@property (nonatomic, copy, readonly, nullable) NSString *playbackError;
@property (nonatomic, copy, readonly, nullable) NSString *statusMessage;
@property (nonatomic, copy, readonly) NSArray<SpotifyMediaItem *> *recentItems;
@property (nonatomic, copy, readonly) NSArray<SpotifyMediaItem *> *queue;
@property (nonatomic, readonly) NSInteger queueIndex;
@property (nonatomic, copy, readonly, nullable) NSString *sourceTitle;
@property (nonatomic, copy, nullable) NSString *sourceArtistID;
@property (nonatomic, copy) NSString *sourceKind;
@property (nonatomic, readonly) BOOL shuffled;
@property (nonatomic, readonly) NSInteger repeatMode;
@property (nonatomic, readonly) NSInteger nextIndex;
@property (nonatomic, readonly) NSInteger previousIndex;
@property (nonatomic, readonly) NSInteger upcomingIndex;
@property (nonatomic, readonly) BOOL liked;
@property (nonatomic, readonly) NSArray<SpotifyMediaItem *> *likedSongs;
@property (nonatomic, readonly) NSUInteger followedArtistCount;
@property (nonatomic, copy) NSString *accountKey;
- (void)toggleLiked;
- (void)toggleShuffle;
- (void)cycleRepeat;
- (void)playQueue:(NSArray<SpotifyMediaItem *> *)queue atIndex:(NSInteger)index sourceTitle:(nullable NSString *)sourceTitle;
- (void)playAtIndex:(NSInteger)index;
- (void)playItem:(SpotifyMediaItem *)item;
- (void)togglePlaying;
- (void)seekToProgress:(float)progress;
- (void)stop;
@end

NS_ASSUME_NONNULL_END

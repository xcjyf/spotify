//
//  SpotifyNowPlayingViewController.h
//  spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

@class SpotifyPlaybackState;
@class SpotifyMiniPlayerView;

extern NSNotificationName const SpotifyDidSelectMediaItemNotification;

@interface SpotifyNowPlayingViewController : UIViewController
@property (nonatomic, copy) void (^openArtist)(NSDictionary *artist);
- (instancetype)initWithPlaybackState:(SpotifyPlaybackState *)playbackState;
- (void)configureTransitionFromMiniPlayer:(SpotifyMiniPlayerView *)miniPlayer;
@end

NS_ASSUME_NONNULL_END

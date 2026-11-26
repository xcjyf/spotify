//
//  SpotifyMiniPlayerView.h
//  spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

@class SpotifyPlaybackState;

@interface SpotifyMiniPlayerView : UIView
- (instancetype)initWithPlaybackState:(SpotifyPlaybackState *)playbackState;
@property (nonatomic, strong, readonly) UIView *transitionArtworkView;
@property (nonatomic, copy) void (^openHandler)(void);
@end

NS_ASSUME_NONNULL_END

//
//  SpotifyPlaylistDetailViewController.h
//  spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

@class SpotifyPlaybackState;
@interface SpotifyPlaylistDetailViewController : UIViewController
@property (nonatomic, strong) SpotifyPlaybackState *favoritesState;
- (instancetype)initWithPlaylist:(SpotifyMediaItem *)playlist;
@end

NS_ASSUME_NONNULL_END

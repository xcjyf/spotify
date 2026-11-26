#import "SpotifyAccountDrawer.h"

@class SpotifyPlaybackState;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAccountViewController : UIViewController
- (instancetype)initWithPage:(SpotifyAccountPage)page
                 displayName:(NSString *)displayName
                 playbackState:(SpotifyPlaybackState *)playbackState;
@end

NS_ASSUME_NONNULL_END

#import <UIKit/UIKit.h>

@class SpotifyMiniPlayerView;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyPlayerTransition : NSObject <UIViewControllerTransitioningDelegate>

- (instancetype)initWithMiniPlayer:(SpotifyMiniPlayerView *)miniPlayer;
- (void)attachToPlayer:(UIViewController *)player
               artwork:(UIView *)artwork
                header:(UIView *)header
               content:(UIScrollView *)content;

@end

NS_ASSUME_NONNULL_END

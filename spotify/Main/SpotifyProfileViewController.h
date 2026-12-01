#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class SpotifyPlaybackState;

@interface SpotifyProfileViewController : UIViewController
- (instancetype)initWithDisplayName:(NSString *)displayName
                            isGuest:(BOOL)isGuest
                      playbackState:(SpotifyPlaybackState *)playbackState;
@property (nonatomic, copy, nullable) void (^settingsHandler)(void);
@end

NS_ASSUME_NONNULL_END

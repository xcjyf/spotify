#import <UIKit/UIKit.h>

@interface SpotifyPodcastVideoCell : UICollectionViewCell
- (void)configureWithPreview:(NSString *)preview cover:(NSString *)cover title:(NSString *)title
                    subtitle:(NSString *)subtitle duration:(NSString *)duration showsControls:(BOOL)showsControls;
@end

@interface SpotifyPodcastFollowingCell : UICollectionViewCell
@property (nonatomic, copy) void (^browseHandler)(void);
@end

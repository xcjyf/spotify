#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifyAccountPage) {
    SpotifyAccountPageProfile,
    SpotifyAccountPageHistory,
    SpotifyAccountPageAddAccount,
    SpotifyAccountPagePremium,
    SpotifyAccountPageStatistics,
    SpotifyAccountPageUpdates,
    SpotifyAccountPageSettings
};

@interface SpotifyAccountDrawer : UIView
- (instancetype)initWithDisplayName:(NSString *)displayName;
@property (nonatomic, copy, nullable) void (^pageHandler)(SpotifyAccountPage page);
- (void)showInView:(UIView *)host;
@end

NS_ASSUME_NONNULL_END

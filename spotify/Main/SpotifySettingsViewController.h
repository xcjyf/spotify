#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySettingsViewController : UIViewController
@property (nonatomic, copy, nullable) void (^logoutHandler)(void);
@end

NS_ASSUME_NONNULL_END

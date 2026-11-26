#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyProfileViewController : UIViewController
- (instancetype)initWithDisplayName:(NSString *)displayName isGuest:(BOOL)isGuest;
@property (nonatomic, copy, nullable) void (^settingsHandler)(void);
@end

NS_ASSUME_NONNULL_END

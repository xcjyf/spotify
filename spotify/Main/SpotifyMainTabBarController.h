//
//  SpotifyMainTabBarController.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyMainTabBarController : UITabBarController
- (instancetype)initWithDisplayName:(NSString *)displayName accountIdentifier:(nullable NSString *)accountIdentifier;
@end

NS_ASSUME_NONNULL_END

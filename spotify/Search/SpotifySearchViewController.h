//
//  SpotifySearchViewController.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchViewController : UIViewController
- (instancetype)initWithAccountIdentifier:(nullable NSString *)identifier initialQuery:(nullable NSString *)query;
@end

NS_ASSUME_NONNULL_END

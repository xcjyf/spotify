//
//  SpotifyHomeViewController.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyHomeViewController : UIViewController
@property (nonatomic, copy, nullable) void (^openAccountMenu)(void);
@end

NS_ASSUME_NONNULL_END

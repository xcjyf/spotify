//
//  SpotifyTheme.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyTheme : NSObject

+ (UIColor *)background;
+ (UIColor *)surface;
+ (UIColor *)surfaceHighlight;
+ (UIColor *)textPrimary;
+ (UIColor *)textSecondary;
+ (UIColor *)accent;

+ (UIFont *)title:(CGFloat)size;
+ (UIFont *)boldTitle:(CGFloat)size;
+ (UIFont *)body:(CGFloat)size;

@end

NS_ASSUME_NONNULL_END

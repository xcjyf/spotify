#import "SpotifyTheme.h"

@implementation SpotifyTheme

+ (UIColor *)background { return [UIColor colorWithRed:0.071 green:0.071 blue:0.071 alpha:1]; }
+ (UIColor *)surface { return [UIColor colorWithRed:0.094 green:0.094 blue:0.094 alpha:1]; }
+ (UIColor *)surfaceHighlight { return [UIColor colorWithRed:0.157 green:0.157 blue:0.157 alpha:1]; }
+ (UIColor *)textPrimary { return UIColor.whiteColor; }
+ (UIColor *)textSecondary { return [UIColor colorWithRed:0.702 green:0.702 blue:0.702 alpha:1]; }
+ (UIColor *)accent { return [UIColor colorWithRed:0.114 green:0.725 blue:0.329 alpha:1]; }

+ (UIFont *)title:(CGFloat)size { return [UIFont systemFontOfSize:size weight:UIFontWeightBold]; }
+ (UIFont *)boldTitle:(CGFloat)size { return [UIFont systemFontOfSize:size weight:UIFontWeightHeavy]; }
+ (UIFont *)body:(CGFloat)size { return [UIFont systemFontOfSize:size weight:UIFontWeightRegular]; }

@end

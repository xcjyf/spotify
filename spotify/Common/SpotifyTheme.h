//
//  SpotifyTheme.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyTheme : NSObject

// 页面底色，例如首页的近黑色背景。
+ (UIColor *)background;
// 容器底色，例如卡片或面板的背景，比页面底色稍亮。
+ (UIColor *)surface;
// 更亮一档的容器底色，例如首页未选中的筛选按钮。
+ (UIColor *)surfaceHighlight;
// 主要文字颜色，用于标题、歌名等。
+ (UIColor *)textPrimary;
// 次要文字颜色，用于副标题、歌手名等。
+ (UIColor *)textSecondary;
// 绿色强调色，用于突出选中状态等元素。
+ (UIColor *)accent;

// 返回指定字号的系统粗体，用于普通标题。
+ (UIFont *)title:(CGFloat)size;
// 返回指定字号的系统特粗体，用于需要更醒目的标题。
+ (UIFont *)boldTitle:(CGFloat)size;
// 返回指定字号的系统常规字体，用于正文或说明文字。
+ (UIFont *)body:(CGFloat)size;

@end

NS_ASSUME_NONNULL_END

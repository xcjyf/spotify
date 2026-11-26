//
//  SpotifySectionHeaderView.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySectionHeaderView : UICollectionReusableView
- (void)configureWithTitle:(NSString *)title;
- (void)configureWithTitle:(NSString *)title subtitle:(NSString *)subtitle;
- (void)configureWithTitle:(NSString *)title prominent:(BOOL)prominent;
@end

NS_ASSUME_NONNULL_END

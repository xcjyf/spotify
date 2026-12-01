//
//  SpotifyCoverView.h
//  spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyCoverView : UIView

@property (nonatomic, assign) BOOL symbolHidden;//所占图是否被隐藏
@property (nonatomic, copy, nullable) void (^artworkDidChange)(UIImage * _Nonnull image);

- (void)configureWithItem:(SpotifyMediaItem *)item;
- (void)configureWithItem:(SpotifyMediaItem *)item thumbnailPixelSize:(NSUInteger)size;
- (void)configureWithColors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol;

@end

NS_ASSUME_NONNULL_END

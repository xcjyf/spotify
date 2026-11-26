//
//  SpotifyCoverView.h
//  spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyCoverView : UIView

@property (nonatomic, assign) BOOL symbolHidden;
@property (nonatomic, copy, nullable) void (^artworkDidChange)(UIImage * _Nonnull image);

- (void)configureWithArtworkName:(NSString *)artworkName colors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol;
- (void)configureWithItem:(SpotifyMediaItem *)item;
- (void)configureWithColors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol;
- (void)configureWithColors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol title:(nullable NSString *)title;

@end

NS_ASSUME_NONNULL_END

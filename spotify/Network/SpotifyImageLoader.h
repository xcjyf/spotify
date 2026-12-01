//
//  SpotifyImageLoader.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyImageLoader : NSObject

+ (instancetype)shared;

- (void)loadImageWithURL:(NSString *)url completion:(void (^)(UIImage * _Nullable image))completion;

- (void)loadThumbnailWithURL:(NSString *)url pixelSize:(NSUInteger)size
                 completion:(void (^)(UIImage * _Nullable image))completion;

@end

NS_ASSUME_NONNULL_END

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyReleaseCardCell : UICollectionViewCell

- (void)configureWithArtist:(NSString *)artist
               albumDetails:(NSString *)albumDetails
                 trackCount:(NSInteger)trackCount
                trackTitles:(NSArray<NSString *> *)trackTitles
                artworkName:(NSString *)artworkName
                      color:(UIColor *)color;

@end

NS_ASSUME_NONNULL_END

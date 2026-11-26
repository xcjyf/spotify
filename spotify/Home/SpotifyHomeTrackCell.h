#import <UIKit/UIKit.h>

@class SpotifyMediaItem;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyHomeTrackCell : UICollectionViewCell

- (void)configureWithItem:(SpotifyMediaItem *)item;

@end

NS_ASSUME_NONNULL_END

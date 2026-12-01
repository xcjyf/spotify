#import <UIKit/UIKit.h>
@class SpotifyMediaItem;
@interface SpotifyRadioCell : UICollectionViewCell
- (void)configureWithItem:(SpotifyMediaItem *)item;
@end

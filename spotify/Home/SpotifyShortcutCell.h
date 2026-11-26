//
//  SpotifyShortcutCell.h
//  spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyShortcutCell : UICollectionViewCell
- (void)configureWithItem:(SpotifyMediaItem *)item;
@end

NS_ASSUME_NONNULL_END

//
//  SpotifyLibraryCell.h
//  spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLibraryCell : UITableViewCell
- (void)configureWithItem:(SpotifyMediaItem *)item;
- (void)configureQueueItem:(SpotifyMediaItem *)item current:(BOOL)current;
@end

NS_ASSUME_NONNULL_END

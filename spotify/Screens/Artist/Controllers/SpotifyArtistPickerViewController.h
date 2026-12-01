#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyArtistPickerViewController : UIViewController

- (instancetype)initWithArtists:(NSArray<NSDictionary *> *)artists
                   onSelection:(void (^)(NSDictionary *artist))onSelection;

@end

NS_ASSUME_NONNULL_END

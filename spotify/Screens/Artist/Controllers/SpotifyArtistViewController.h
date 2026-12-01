#import <UIKit/UIKit.h>
@class SpotifyPlaybackState;

@interface SpotifyArtistViewController : UIViewController
- (instancetype)initWithArtist:(NSDictionary *)artist state:(SpotifyPlaybackState *)state;
@property (nonatomic, copy) void (^onReturn)(void);
@end

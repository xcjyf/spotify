//
//  SpotifyLibraryViewController.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class SpotifyPlaybackState;

@interface SpotifyLibraryViewController : UIViewController
- (instancetype)initWithOwner:(NSString *)owner playbackState:(SpotifyPlaybackState *)playbackState;
@property (nonatomic, copy, nullable) void (^accountMenuHandler)(void);
@end

NS_ASSUME_NONNULL_END

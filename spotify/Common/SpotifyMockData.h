//
//  SpotifyMockData.h
//  spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyMockData : NSObject

+ (NSArray<SpotifyMediaItem *> *)recentItems;
+ (NSArray<SpotifyMediaItem *> *)radioItems;
+ (NSArray<SpotifyMediaItem *> *)madeForYouItems;
+ (NSArray<SpotifyMediaItem *> *)popularItems;
+ (NSArray<SpotifyMediaItem *> *)newSongItems;
+ (NSArray<SpotifyMediaItem *> *)categoryItems;
+ (NSArray<SpotifyMediaItem *> *)libraryItems;

@end

NS_ASSUME_NONNULL_END

//
//  SpotifyAPIClient.h
//  spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyModels.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^SpotifyItemsCompletion)(NSArray<SpotifyMediaItem *> *items, NSError * _Nullable error);

typedef void (^SpotifyPlaybackURLCompletion)(NSURL * _Nullable url, BOOL preview, NSError * _Nullable error);

@interface SpotifyAPIClient : NSObject

+ (instancetype)shared;

- (nullable NSURLSessionDataTask *)fetchPlaybackURLForSongID:(NSString *)songID completion:(SpotifyPlaybackURLCompletion)completion;
- (void)fetchCreditsForSong:(SpotifyMediaItem *)song completion:(void (^)(NSArray<NSDictionary *> *credits))completion;
- (void)fetchPortraitForArtist:(NSString *)artistID completion:(void (^)(NSString *url))completion;
- (void)searchSongsWithKeyword:(NSString *)keyword limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchRecommendPlaylistsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchNewSongsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchTopPlaylistsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchPlaylistTracksWithId:(NSString *)playlistId limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;

@end

NS_ASSUME_NONNULL_END

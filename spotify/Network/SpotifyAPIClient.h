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
- (void)artistRequest:(NSString *)path query:(NSDictionary *)query completion:(void (^)(NSDictionary * _Nullable json, NSError * _Nullable error))completion;
- (NSArray<SpotifyMediaItem *> *)songsFromResponse:(NSArray *)songs;
- (void)artistsForSong:(SpotifyMediaItem *)song completion:(void (^)(NSArray<NSDictionary *> *artists))completion;

- (nullable NSURLSessionDataTask *)fetchPlaybackURLForSongID:(NSString *)songID completion:(SpotifyPlaybackURLCompletion)completion;
- (void)fetchCreditsForSong:(SpotifyMediaItem *)song completion:(void (^)(NSArray<NSDictionary *> *credits))completion;
- (void)fetchPortraitForArtist:(NSString *)artistID completion:(void (^)(NSString *url))completion;
- (void)searchSongsWithKeyword:(NSString *)keyword limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchRecommendPlaylistsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchNewSongsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchRecommendedRadioStationsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchRadioProgramsWithID:(NSString *)identifier limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchTopArtistsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchTopPlaylistsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchTopPlaylistsForCategory:(nullable NSString *)category limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;
- (void)fetchPlaylistTracksWithId:(NSString *)playlistId limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion;

@end

NS_ASSUME_NONNULL_END

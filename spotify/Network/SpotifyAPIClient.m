#import "SpotifyAPIClient.h"
#import "SpotifyDiskCache.h"

static NSString *JoinArtists(NSArray *artists) {
    if (![artists isKindOfClass:[NSArray class]]) return @"";
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (id obj in artists) {
        if ([obj isKindOfClass:[NSDictionary class]]) {
            NSString *name = obj[@"name"];
            if ([name isKindOfClass:[NSString class]] && name.length) {
                [names addObject:name];
            }
        }
    }
    return [names componentsJoinedByString:@" / "];
}

static NSArray *ArtistIdentities(NSArray *raw) {
    NSMutableArray *artists = [NSMutableArray array];
    for (NSDictionary *entry in [raw isKindOfClass:NSArray.class] ? raw : @[]) {
        if (![entry isKindOfClass:NSDictionary.class] || ![entry[@"name"] isKindOfClass:NSString.class]) continue;
        if (![entry[@"id"] respondsToSelector:@selector(longLongValue)] || [entry[@"id"] longLongValue] <= 0) continue;
        [artists addObject:@{@"id":[entry[@"id"] description], @"name":entry[@"name"]}];
    }
    return artists;
}

static NSString *HTTPSURL(NSString *url) {
    if (![url isKindOfClass:[NSString class]] || url.length == 0) return @"";
    if ([url hasPrefix:@"http://"]) {
        return [@"https://" stringByAppendingString:[url substringFromIndex:7]];
    }
    return url;
}

static NSArray<UIColor *> *PlaceholderColors(void) {
    return @[
        [UIColor colorWithRed:0.25 green:0.45 blue:0.75 alpha:1],
        [UIColor colorWithRed:0.10 green:0.15 blue:0.30 alpha:1]
    ];
}

@implementation SpotifyAPIClient

+ (instancetype)shared {
    static SpotifyAPIClient *client;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        client = [[SpotifyAPIClient alloc] init];
    });
    return client;
}

- (NSURLSessionDataTask *)requestPath:(NSString *)path
                               query:(NSDictionary *)query
                          completion:(void (^)(NSDictionary *json, NSError *error))completion {
    NSURLComponents *components = [NSURLComponents componentsWithString:@"https://msapi.awup.cn"];
    components.path = path;
    NSMutableArray<NSURLQueryItem *> *queryItems = [NSMutableArray array];
    for (NSString *key in query) {
        [queryItems addObject:[NSURLQueryItem queryItemWithName:key value:[query[key] description]]];
    }
    components.queryItems = queryItems;

    NSURL *url = components.URL;
    if (!url) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil, [NSError errorWithDomain:@"SpotifyAPI" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"URL 无效"}]);
        });
        return nil;
    }
    NSLog(@"[SpotifyAPI] GET %@", url.absoluteString);
    NSURLRequest *request = [NSURLRequest requestWithURL:url
                                             cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                         timeoutInterval:20];
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:request
                                                               completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? [(NSHTTPURLResponse *)response statusCode] : -1;
        NSLog(@"[SpotifyAPI] response %ld for %@", (long)status, url.path);
        if (error) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, error); });
            return;
        }
        if (status < 200 || status >= 300) {
            NSError *statusError = [NSError errorWithDomain:@"SpotifyAPI" code:status
                                                   userInfo:@{NSLocalizedDescriptionKey: @"服务暂时不可用"}];
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, statusError); });
            return;
        }
        NSError *jsonError = nil;
        id json = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (![json isKindOfClass:[NSDictionary class]]) {
                NSError *finalError = jsonError ?: [NSError errorWithDomain:@"SpotifyAPI" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"返回数据格式错误"}];
                completion(nil, finalError);
            } else {
                completion(json, nil);
            }
        });
    }];
    [task resume];
    return task;
}

- (void)requestCachedCatalogPath:(NSString *)path query:(NSDictionary *)query arrayKey:(NSString *)arrayKey
                      completion:(void (^)(NSDictionary *, NSError *))completion {
    static SpotifyDiskCache *diskCache;
    static dispatch_queue_t cacheQueue;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        diskCache = [[SpotifyDiskCache alloc] initWithDirectoryName:@"SpotifyCatalog-v1" byteLimit:4 * 1024 * 1024];
        cacheQueue = dispatch_queue_create("spotify.catalog-cache", DISPATCH_QUEUE_SERIAL);
    });

    NSURLComponents *key = [[NSURLComponents alloc] init];
    key.path = path;
    NSMutableArray<NSURLQueryItem *> *items = [NSMutableArray array];
    for (NSString *name in [query.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        [items addObject:[NSURLQueryItem queryItemWithName:name value:[query[name] description]]];
    }
    if (items.count) key.queryItems = items;
    NSString *cacheKey = key.string;

    dispatch_async(cacheQueue, ^{
        NSTimeInterval age = 0;
        NSData *data = [diskCache dataForKey:cacheKey age:&age];
        id payload = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
        NSDictionary *cached = [self isUsableCatalogResponse:payload arrayKey:arrayKey] ? payload : nil;

        dispatch_async(dispatch_get_main_queue(), ^{
            if (cached) {
                NSLog(@"[SpotifyCatalogCache] %@ %@", age < 15 * 60 ? @"HIT" : @"STALE", cacheKey);
                completion(cached, nil);
                if (age < 15 * 60) return;
            }

            [self requestPath:path query:query completion:^(NSDictionary *json, NSError *error) {
                if (error || ![self isUsableCatalogResponse:json arrayKey:arrayKey]) {
                    if (!cached) {
                        completion(nil, error ?: [NSError errorWithDomain:@"SpotifyAPI" code:-1
                            userInfo:@{NSLocalizedDescriptionKey: @"目录数据暂不可用"}]);
                    }
                    return;
                }
                dispatch_async(cacheQueue, ^{
                    NSData *fresh = [NSJSONSerialization dataWithJSONObject:json options:0 error:NULL];
                    if (fresh) [diskCache storeData:fresh forKey:cacheKey];
                    if (![cached isEqualToDictionary:json]) {
                        dispatch_async(dispatch_get_main_queue(), ^{ completion(json, nil); });
                    }
                });
            }];
        });
    });
}

- (BOOL)isUsableCatalogResponse:(id)response arrayKey:(NSString *)arrayKey {
    if (![response isKindOfClass:NSDictionary.class]) return NO;
    id code = response[@"code"];
    id entries = response[arrayKey];
    return [code respondsToSelector:@selector(integerValue)] && [code integerValue] == 200 &&
        [entries isKindOfClass:NSArray.class] && [entries count] > 0 &&
        [entries firstObject] && [[entries firstObject] isKindOfClass:NSDictionary.class];
}

- (NSURLSessionDataTask *)fetchPlaybackURLForSongID:(NSString *)songID completion:(SpotifyPlaybackURLCompletion)completion {
    return [self requestPath:@"/song/url/v1"
                       query:@{@"id": songID, @"level": @"standard",
                               @"timestamp": @((long long)(NSDate.date.timeIntervalSince1970 * 1000))}
                  completion:^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(nil, NO, error);
            return;
        }

        id entries = json[@"data"];
        id entry = [entries isKindOfClass:[NSArray class]] ? [entries firstObject] : nil;
        if (![entry isKindOfClass:[NSDictionary class]]) entry = nil;
        NSURL *url = [NSURL URLWithString:HTTPSURL(entry[@"url"])];
        id rawCode = entry[@"code"];
        NSInteger code = [rawCode respondsToSelector:@selector(integerValue)] ? [rawCode integerValue] : 0;
        if (code != 200 || ![url.scheme.lowercaseString isEqualToString:@"https"] || url.host.length == 0) {
            NSError *unavailable = [NSError errorWithDomain:@"SpotifyPlaybackSource" code:code
                                                   userInfo:@{NSLocalizedDescriptionKey: @"这首歌暂无可播放音源"}];
            completion(nil, NO, unavailable);
            return;
        }

        BOOL preview = [entry[@"freeTrialInfo"] isKindOfClass:[NSDictionary class]];
        completion(url, preview, nil);
    }];
}

- (void)artistRequest:(NSString *)path query:(NSDictionary *)query completion:(void (^)(NSDictionary *, NSError *))completion {
    [self requestPath:path query:query completion:^(NSDictionary *json, NSError *error) {
        if (!error && [json[@"code"] integerValue] != 200)
            error = [NSError errorWithDomain:@"SpotifyAPI" code:[json[@"code"] integerValue] userInfo:nil];
        completion(error ? nil : json, error);
    }];
}

- (void)artistsForSong:(SpotifyMediaItem *)song completion:(void (^)(NSArray<NSDictionary *> *))completion {
    if (song.artists.count || !song.identifier.length) { completion(song.artists ?: @[]); return; }
    [self artistRequest:@"/song/detail" query:@{@"ids":song.identifier} completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *first = [json[@"songs"] firstObject];
        song.artists = ArtistIdentities(first[@"ar"]);
        completion(song.artists);
    }];
}

- (NSArray *)songsFromResponse:(NSArray *)songs {
    NSMutableArray<SpotifyMediaItem *> *items = [NSMutableArray array];
    for (NSDictionary *song in songs) {
        if (![song isKindOfClass:[NSDictionary class]]) continue;
        NSString *artists = JoinArtists(song[@"ar"]);
        SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:song[@"name"] ?: @""
                                                        subtitle:artists
                                                          symbol:@"music.note"
                                                          colors:PlaceholderColors()];
        item.identifier = [song[@"id"] stringValue];
        item.itemType = SpotifyMediaItemTypeSong;
        item.coverURL = HTTPSURL(song[@"al"][@"picUrl"]);
        item.artistName = artists;
        item.artists = ArtistIdentities(song[@"ar"]);
        item.duration = [song[@"dt"] integerValue];
        [items addObject:item];
    }
    return items;
}

- (void)fetchPortraitForArtist:(NSString *)artistID completion:(void (^)(NSString *))completion {
    [self requestPath:@"/artist/detail" query:@{@"id":artistID} completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *data = [json[@"data"] isKindOfClass:NSDictionary.class] ? json[@"data"] : nil;
        NSDictionary *artist = [data[@"artist"] isKindOfClass:NSDictionary.class] ? data[@"artist"] : nil;
        completion(HTTPSURL(artist[@"avatar"] ?: artist[@"cover"]));
    }];
}

- (void)fetchCreditsForSong:(SpotifyMediaItem *)song completion:(void (^)(NSArray<NSDictionary *> *))completion {
    if (!song.identifier.length) { completion(@[]); return; }
    dispatch_group_t group = dispatch_group_create();
    __block NSArray *artists;
    __block NSString *lyrics;
    dispatch_group_enter(group);
    [self requestPath:@"/song/detail" query:@{@"ids":song.identifier} completion:^(NSDictionary *json, NSError *error) {
        NSArray *songs = [json[@"songs"] isKindOfClass:NSArray.class] ? json[@"songs"] : nil;
        NSDictionary *detail = [songs.firstObject isKindOfClass:NSDictionary.class] ? songs.firstObject : nil;
        artists = [detail[@"ar"] isKindOfClass:NSArray.class] ? detail[@"ar"] : nil;
        dispatch_group_leave(group);
    }];
    dispatch_group_enter(group);
    [self requestPath:@"/lyric" query:@{@"id":song.identifier} completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *lrc = [json[@"lrc"] isKindOfClass:NSDictionary.class] ? json[@"lrc"] : nil;
        lyrics = [lrc[@"lyric"] isKindOfClass:NSString.class] ? lrc[@"lyric"] : @"";
        dispatch_group_leave(group);
    }];
    dispatch_group_notify(group, dispatch_get_main_queue(), ^{
        NSMutableOrderedSet *names = [NSMutableOrderedSet orderedSet];
        NSMutableDictionary *roles = [NSMutableDictionary dictionary], *ids = [NSMutableDictionary dictionary];
        for (NSDictionary *artist in artists) {
            if (![artist isKindOfClass:NSDictionary.class]) continue;
            NSString *name = artist[@"name"];
            if (![name isKindOfClass:NSString.class] || !name.length) continue;
            [names addObject:name];
            roles[name] = [NSMutableOrderedSet orderedSetWithObject:@"主要艺人"];
            if ([artist[@"id"] longLongValue] > 0) ids[name] = [artist[@"id"] description];
        }
        if (!names.count) {
            for (NSString *name in [(song.artistName ?: song.subtitle) componentsSeparatedByString:@" / "]) {
                if (!name.length) continue;
                [names addObject:name];
                roles[name] = [NSMutableOrderedSet orderedSetWithObject:@"主要艺人"];
            }
        }
        NSRegularExpression *pattern = [NSRegularExpression regularExpressionWithPattern:@"^(?:\\[[^\\]]+\\])*\\s*(作词|作曲|编曲|制作人|作詞|作曲者|編曲)\\s*[:：]\\s*(.+)$" options:0 error:nil];
        for (NSString *line in [lyrics componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
            NSTextCheckingResult *match = [pattern firstMatchInString:line options:0 range:NSMakeRange(0,line.length)];
            if (!match) continue;
            NSString *role = [line substringWithRange:[match rangeAtIndex:1]];
            NSString *people = [line substringWithRange:[match rangeAtIndex:2]];
            for (NSString *part in [people componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"/、"]]) {
                NSString *name = [part stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
                if (!name.length) continue;
                [names addObject:name];
                if (!roles[name]) roles[name] = [NSMutableOrderedSet orderedSet];
                [roles[name] addObject:role];
            }
        }
        NSMutableArray *credits = [NSMutableArray array];
        for (NSString *name in names) [credits addObject:@{@"name":name, @"roles":[roles[name] array], @"id":ids[name] ?: @""}];
        completion(credits);
    });
}

- (void)searchSongsWithKeyword:(NSString *)keyword limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    [self requestPath:@"/cloudsearch"
               query:@{@"keywords": keyword ?: @"", @"limit": @(limit)}
          completion:^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(@[], error);
            return;
        }
        id result = json[@"result"];
        id rawSongs = [result isKindOfClass:[NSDictionary class]] ? result[@"songs"] : nil;
        NSArray *songs = [rawSongs isKindOfClass:[NSArray class]] ? rawSongs : @[];
        completion([self songsFromResponse:songs], nil);
    }];
}

- (void)fetchRecommendPlaylistsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    [self requestCachedCatalogPath:@"/personalized/playlist"
                           query:@{@"limit": @(limit)} arrayKey:@"result"
          completion:^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(@[], error);
            return;
        }
        NSArray *list = json[@"result"];
        NSMutableArray<SpotifyMediaItem *> *items = [NSMutableArray array];
        for (NSDictionary *playlist in list) {
            if (![playlist isKindOfClass:[NSDictionary class]]) continue;
            NSString *count = [playlist[@"trackCount"] description];
            SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:playlist[@"name"] ?: @""
                                                            subtitle:[NSString stringWithFormat:@"歌单 · %@ 首", count]
                                                              symbol:@"music.note.list"
                                                              colors:PlaceholderColors()];
            item.identifier = [playlist[@"id"] stringValue];
            item.itemType = SpotifyMediaItemTypePlaylist;
            item.coverURL = HTTPSURL(playlist[@"picUrl"]);
            [items addObject:item];
        }
        completion(items, nil);
    }];
}

- (void)fetchNewSongsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    [self requestCachedCatalogPath:@"/personalized/newsong"
                           query:@{@"limit": @(limit)} arrayKey:@"result"
          completion:^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(@[], error);
            return;
        }
        NSArray *list = json[@"result"];
        NSMutableArray<SpotifyMediaItem *> *items = [NSMutableArray array];
        for (NSDictionary *entry in list) {
            if (![entry isKindOfClass:[NSDictionary class]]) continue;
            NSDictionary *song = [entry[@"song"] isKindOfClass:[NSDictionary class]] ? entry[@"song"] : entry;
            NSString *artists = JoinArtists(song[@"ar"]);
            if (artists.length == 0) artists = JoinArtists(song[@"artists"]);
            id album = song[@"al"];
            if (![album isKindOfClass:[NSDictionary class]]) album = song[@"album"];
            NSString *cover = [album isKindOfClass:[NSDictionary class]] ? HTTPSURL(album[@"picUrl"]) : @"";
            if (cover.length == 0) cover = HTTPSURL(entry[@"picUrl"]);
            SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:song[@"name"] ?: entry[@"name"] ?: @""
                                                            subtitle:artists
                                                              symbol:@"music.note"
                                                              colors:PlaceholderColors()];
            item.identifier = [song[@"id"] stringValue];
            item.itemType = SpotifyMediaItemTypeSong;
            item.coverURL = cover;
            item.artistName = artists;
            item.artists = ArtistIdentities(song[@"ar"] ?: song[@"artists"]);
            id duration = song[@"dt"];
            if (![duration respondsToSelector:@selector(integerValue)]) duration = song[@"duration"];
            item.duration = [duration respondsToSelector:@selector(integerValue)] ? [duration integerValue] : 0;
            [items addObject:item];
        }
        completion(items, nil);
    }];
}

- (void)fetchRecommendedRadioStationsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    [self requestCachedCatalogPath:@"/dj/recommend" query:@{} arrayKey:@"djRadios" completion:^(NSDictionary *json, NSError *error) {
        NSArray *stations = [json[@"djRadios"] isKindOfClass:NSArray.class] ? json[@"djRadios"] : @[];
        NSArray<UIColor *> *colors = @[[UIColor colorWithRed:1 green:0.65 blue:0.46 alpha:1],
                                     [UIColor colorWithRed:0.98 green:0.49 blue:0.46 alpha:1],
                                     [UIColor colorWithRed:0.97 green:0.85 blue:0.44 alpha:1]];
        NSMutableArray<SpotifyMediaItem *> *items = [NSMutableArray array];
        for (NSDictionary *station in stations) {
            if (items.count >= limit) break;
            if (![station isKindOfClass:NSDictionary.class]) continue;
            NSNumber *identifier = station[@"id"];
            NSString *title = station[@"name"];
            if (![identifier isKindOfClass:NSNumber.class] || identifier.longLongValue <= 0 ||
                ![title isKindOfClass:NSString.class] || !title.length) continue;
            NSNumber *count = station[@"programCount"];
            NSString *subtitle = [count isKindOfClass:NSNumber.class] ? [NSString stringWithFormat:@"%@ 期节目", count] : @"电台";
            SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:title subtitle:subtitle symbol:@"radio"
                                                            colors:@[colors[items.count % colors.count]]];
            item.identifier = identifier.stringValue;
            item.coverURL = HTTPSURL(station[@"picUrl"]);
            item.itemType = SpotifyMediaItemTypeRadio;
            [items addObject:item];
        }
        completion(items, error);
    }];
}

- (void)fetchRadioProgramsWithID:(NSString *)identifier limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    [self artistRequest:@"/dj/program" query:@{@"rid": identifier, @"limit": @(limit)} completion:^(NSDictionary *json, NSError *error) {
        NSArray *programs = [json[@"programs"] isKindOfClass:NSArray.class] ? json[@"programs"] : @[];
        NSMutableArray<SpotifyMediaItem *> *items = [NSMutableArray array];
        for (NSDictionary *program in programs) {
            if (![program isKindOfClass:NSDictionary.class]) continue;
            NSDictionary *song = [program[@"mainSong"] isKindOfClass:NSDictionary.class] ? program[@"mainSong"] : nil;
            NSNumber *trackID = program[@"mainTrackId"];
            if (![trackID isKindOfClass:NSNumber.class] || trackID.longLongValue <= 0) trackID = song[@"id"];
            NSString *title = program[@"name"];
            if (![trackID isKindOfClass:NSNumber.class] || trackID.longLongValue <= 0 ||
                ![title isKindOfClass:NSString.class] || !title.length) continue;

            NSDictionary *radio = [program[@"radio"] isKindOfClass:NSDictionary.class] ? program[@"radio"] : nil;
            NSString *station = [radio[@"name"] isKindOfClass:NSString.class] ? radio[@"name"] : @"电台节目";
            SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:title subtitle:station symbol:@"mic.fill" colors:PlaceholderColors()];
            item.identifier = trackID.stringValue;
            item.coverURL = HTTPSURL(program[@"coverUrl"]);
            item.itemType = SpotifyMediaItemTypeSong;
            item.artistName = station;
            NSNumber *duration = program[@"duration"];
            if (![duration isKindOfClass:NSNumber.class]) duration = song[@"duration"];
            item.duration = [duration isKindOfClass:NSNumber.class] ? duration.integerValue : 0;
            [items addObject:item];
        }
        completion(items, error);
    }];
}

- (void)fetchTopArtistsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    [self requestCachedCatalogPath:@"/top/artists" query:@{@"limit": @(limit)} arrayKey:@"artists" completion:^(NSDictionary *json, NSError *error) {
        NSArray *artists = [json[@"artists"] isKindOfClass:NSArray.class] ? json[@"artists"] : @[];
        NSMutableArray<SpotifyMediaItem *> *items = [NSMutableArray array];
        for (id artist in artists) {
            if (![artist isKindOfClass:NSDictionary.class]) continue;
            id identifier = artist[@"id"];
            NSString *name = artist[@"name"];
            if (![identifier respondsToSelector:@selector(longLongValue)] || [identifier longLongValue] <= 0 ||
                ![name isKindOfClass:NSString.class] || !name.length) continue;
            SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:name subtitle:@"艺人" symbol:@"person.fill" colors:PlaceholderColors()];
            item.identifier = [identifier description];
            item.itemType = SpotifyMediaItemTypeArtist;
            NSString *portrait = HTTPSURL(artist[@"img1v1Url"]);
            item.coverURL = portrait.length ? portrait : HTTPSURL(artist[@"picUrl"]);
            [items addObject:item];
            if (items.count == limit) break;
        }
        completion(items, error);
    }];
}

- (void)fetchTopPlaylistsWithLimit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    [self fetchTopPlaylistsForCategory:nil limit:limit completion:completion];
}

- (void)fetchTopPlaylistsForCategory:(NSString *)category limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    NSMutableDictionary *query = [@{@"limit": @(limit)} mutableCopy];
    if (category.length) query[@"cat"] = category;
    void (^handleResponse)(NSDictionary *, NSError *) = ^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(@[], error);
            return;
        }
        NSArray *list = json[@"playlists"];
        NSMutableArray<SpotifyMediaItem *> *items = [NSMutableArray array];
        for (NSDictionary *playlist in list) {
            if (![playlist isKindOfClass:[NSDictionary class]]) continue;
            NSString *count = [playlist[@"trackCount"] description];
            SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:playlist[@"name"] ?: @""
                                                            subtitle:[NSString stringWithFormat:@"歌单 · %@ 首", count]
                                                              symbol:@"music.note.list"
                                                              colors:PlaceholderColors()];
            item.identifier = [playlist[@"id"] stringValue];
            item.itemType = SpotifyMediaItemTypePlaylist;
            item.coverURL = HTTPSURL(playlist[@"coverImgUrl"]);
            [items addObject:item];
        }
        completion(items, nil);
    };
    if (category.length) {
        [self requestPath:@"/top/playlist" query:query completion:handleResponse];
    } else {
        [self requestCachedCatalogPath:@"/top/playlist" query:query arrayKey:@"playlists" completion:handleResponse];
    }
}

- (void)fetchPlaylistTracksWithId:(NSString *)playlistId limit:(NSInteger)limit completion:(SpotifyItemsCompletion)completion {
    [self requestPath:@"/playlist/track/all"
               query:@{@"id": playlistId ?: @"", @"limit": @(limit)}
          completion:^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(@[], error);
            return;
        }
        NSArray *songs = json[@"songs"];
        completion([self songsFromResponse:songs], nil);
    }];
}

@end

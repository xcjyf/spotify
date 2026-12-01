#import "SpotifySearchHistory.h"
#import "SpotifyModels.h"

static NSUInteger const MaximumHistoryCount = 30;

static NSString *StoredText(id value) {
    return [value isKindOfClass:[NSString class]] ? value : @"";
}

static BOOL MatchesSong(NSDictionary *entry, SpotifyMediaItem *song) {
    NSString *identifier = StoredText(entry[@"identifier"]);
    if (identifier.length && song.identifier.length) return [identifier isEqualToString:song.identifier];
    NSString *artist = song.artistName.length ? song.artistName : song.subtitle;
    return [StoredText(entry[@"title"]) caseInsensitiveCompare:song.title] == NSOrderedSame &&
           [StoredText(entry[@"artist"]) caseInsensitiveCompare:artist ?: @""] == NSOrderedSame;
}

@interface SpotifySearchHistory ()
@property (nonatomic, copy) NSString *storageKey;
@property (nonatomic) NSUInteger maximumCount;
@end

@implementation SpotifySearchHistory

- (instancetype)initWithAccountIdentifier:(NSString *)identifier {
    NSString *key = identifier.length ? [@"SpotifyRecentSearches.account." stringByAppendingString:identifier.lowercaseString] : @"SpotifyRecentSearches.guest";
    return [self initWithStorageKey:key maximumCount:MaximumHistoryCount];
}

- (instancetype)initWithStorageKey:(NSString *)key maximumCount:(NSUInteger)limit {
    self = [super init];
    if (self) {
        _storageKey = key.copy;
        _maximumCount = limit;
    }
    return self;
}

- (NSArray<NSDictionary *> *)storedEntries {
    NSArray *saved = [NSUserDefaults.standardUserDefaults arrayForKey:self.storageKey];
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray array];
    for (id entry in saved) {
        if ([entry isKindOfClass:[NSDictionary class]] && StoredText(entry[@"title"]).length) {
            [entries addObject:entry];
            if (entries.count == self.maximumCount) break;
        }
    }
    return entries;
}

- (NSArray<SpotifyMediaItem *> *)songs {
    NSMutableArray<SpotifyMediaItem *> *songs = [NSMutableArray array];
    for (NSDictionary *entry in [self storedEntries]) {
        NSString *artist = StoredText(entry[@"artist"]);
        NSString *symbol = StoredText(entry[@"symbol"]);
        SpotifyMediaItem *song = [SpotifyMediaItem itemWithTitle:StoredText(entry[@"title"])
                                                       subtitle:artist
                                                         symbol:symbol.length ? symbol : @"music.note"
                                                         colors:@[
            [UIColor colorWithRed:0.25 green:0.45 blue:0.75 alpha:1],
            [UIColor colorWithRed:0.10 green:0.15 blue:0.30 alpha:1]
        ]];
        song.itemType = SpotifyMediaItemTypeSong;
        song.identifier = StoredText(entry[@"identifier"]);
        song.coverURL = StoredText(entry[@"coverURL"]);
        song.artistName = artist;
        song.artists = [entry[@"artists"] isKindOfClass:NSArray.class] ? entry[@"artists"] : @[];
        id duration = entry[@"duration"];
        song.duration = [duration isKindOfClass:[NSNumber class]] ? [duration integerValue] : 0;
        [songs addObject:song];
    }
    return songs;
}

- (NSMutableArray<NSDictionary *> *)entriesExcludingSong:(SpotifyMediaItem *)song {
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray array];
    for (NSDictionary *entry in [self storedEntries]) {
        if (!MatchesSong(entry, song)) [entries addObject:entry];
    }
    return entries;
}

- (void)recordSong:(SpotifyMediaItem *)song {
    if (song.itemType != SpotifyMediaItemTypeSong || !song.title.length) return;
    NSMutableArray<NSDictionary *> *entries = [self entriesExcludingSong:song];
    NSString *artist = song.artistName.length ? song.artistName : song.subtitle;
    [entries insertObject:@{
        @"identifier": song.identifier ?: @"",
        @"title": song.title,
        @"artist": artist ?: @"",
        @"artists": song.artists ?: @[],
        @"symbol": song.symbolName ?: @"",
        @"coverURL": song.coverURL ?: @"",
        @"duration": @(song.duration)
    } atIndex:0];
    if (entries.count > self.maximumCount) [entries removeLastObject];
    [NSUserDefaults.standardUserDefaults setObject:entries forKey:self.storageKey];
}

- (void)removeSong:(SpotifyMediaItem *)song {
    [NSUserDefaults.standardUserDefaults setObject:[self entriesExcludingSong:song] forKey:self.storageKey];
}

- (void)clear {
    [NSUserDefaults.standardUserDefaults removeObjectForKey:self.storageKey];
}

@end

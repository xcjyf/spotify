#import "SpotifyPlaybackState.h"
#import "SpotifyAPIClient.h"
#import "SpotifySearchHistory.h"
#import "SpotifyModels.h"
#import <AVFoundation/AVFoundation.h>

NSNotificationName const SpotifyPlaybackStateDidChangeNotification = @"SpotifyPlaybackStateDidChangeNotification";

static void *SpotifyPlayerStatusContext = &SpotifyPlayerStatusContext;
static void *SpotifyPlayerItemStatusContext = &SpotifyPlayerItemStatusContext;

@interface SpotifyPlaybackState ()
@property (nonatomic, copy) NSArray *originalQueue;
@property (nonatomic) BOOL shuffled;
@property (nonatomic) NSInteger repeatMode;
@property (nonatomic) BOOL liked;
@property (nonatomic, strong) SpotifySearchHistory *favorites;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong, nullable) AVPlayerItem *playerItem;
@property (nonatomic, strong) id timeObserver;
@property (nonatomic, strong, nullable) NSURLSessionTask *sourceTask;
@property (nonatomic, strong, nullable) NSURL *previewFile;
@property (nonatomic) NSUInteger sourceGeneration;
@property (nonatomic) NSUInteger seekGeneration;
@property (nonatomic) NSUInteger bufferingGeneration;
@property (nonatomic) BOOL wantsPlayback;
@property (nonatomic) BOOL seeking;
@property (nonatomic) BOOL ended;
@property (nonatomic) BOOL audioSessionActive;
@property (nonatomic, strong, readwrite, nullable) SpotifyMediaItem *item;
@property (nonatomic, readwrite, getter=isPlaying) BOOL playing;
@property (nonatomic, readwrite, getter=isLoading) BOOL loading;
@property (nonatomic, readwrite, getter=isPreview) BOOL preview;
@property (nonatomic, readwrite) BOOL canSeek;
@property (nonatomic, readwrite) NSTimeInterval elapsedTime;
@property (nonatomic, readwrite) NSTimeInterval duration;
@property (nonatomic, copy, readwrite, nullable) NSString *playbackError;
@property (nonatomic, copy, readwrite) NSArray<SpotifyMediaItem *> *recentItems;
@property (nonatomic, copy, readwrite) NSArray<SpotifyMediaItem *> *queue;
@property (nonatomic, readwrite) NSInteger queueIndex;
@property (nonatomic, copy, readwrite, nullable) NSString *sourceTitle;
@end

NSNotificationName const SpotifyLikedSongsDidChangeNotification = @"SpotifyLikedSongsDidChange";

@implementation SpotifyPlaybackState

- (instancetype)init {
    self = [super init];
    if (self) {
        _recentItems = @[];
        _queue = @[];
        _queueIndex = NSNotFound;
        _player = [[AVPlayer alloc] init];
        [_player addObserver:self forKeyPath:@"timeControlStatus" options:NSKeyValueObservingOptionNew context:SpotifyPlayerStatusContext];
        __weak typeof(self) weakSelf = self;
        _timeObserver = [_player addPeriodicTimeObserverForInterval:CMTimeMake(1, 4)
                                                             queue:dispatch_get_main_queue()
                                                        usingBlock:^(CMTime time) {
            [weakSelf updateProgressWithTime:weakSelf.player.currentTime];
        }];

        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserver:self selector:@selector(didFinishItem:) name:AVPlayerItemDidPlayToEndTimeNotification object:nil];
        [center addObserver:self selector:@selector(didFailToFinishItem:) name:AVPlayerItemFailedToPlayToEndTimeNotification object:nil];
        [center addObserver:self selector:@selector(audioInterrupted:) name:AVAudioSessionInterruptionNotification object:nil];
        [center addObserver:self selector:@selector(audioRouteChanged:) name:AVAudioSessionRouteChangeNotification object:nil];
    }
    return self;
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_sourceTask cancel];
    [_player removeTimeObserver:_timeObserver];
    [_player removeObserver:self forKeyPath:@"timeControlStatus" context:SpotifyPlayerStatusContext];
    [_playerItem removeObserver:self forKeyPath:@"status" context:SpotifyPlayerItemStatusContext];
    [_player pause];
    [_player replaceCurrentItemWithPlayerItem:nil];
    [self removePreviewFile];
    [self deactivateAudioSession];
}

- (float)progress {
    return self.duration > 0 ? MIN(1, self.elapsedTime / self.duration) : 0;
}

- (NSString *)statusMessage {
    if (self.playbackError) return self.playbackError;
    if (self.isLoading) return @"正在缓冲…";
    return self.isPreview ? @"试听片段" : nil;
}

- (void)playItem:(SpotifyMediaItem *)item {
    [self playQueue:@[item] atIndex:0 sourceTitle:nil];
}

- (void)playQueue:(NSArray<SpotifyMediaItem *> *)queue atIndex:(NSInteger)index sourceTitle:(NSString *)sourceTitle {
    if (index < 0 || index >= (NSInteger)queue.count) return;
    self.sourceArtistID = nil;
    self.originalQueue = queue;
    self.queue = queue;
    self.sourceTitle = sourceTitle;
    [self playAtIndex:index];
    if (self.shuffled) [self shuffleRemaining];
}

- (void)playAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.queue.count) return;
    self.queueIndex = index;
    self.item = self.queue[index];
    self.liked = self.item.identifier.length && [[self.likedSongs valueForKey:@"identifier"] containsObject:self.item.identifier];
    [self recordSelection:self.item];
    [self loadCurrentItem];
}

- (void)setAccountKey:(NSString *)accountKey {
    _accountKey = accountKey.copy;
    self.favorites = [[SpotifySearchHistory alloc] initWithStorageKey:[@"SpotifyFavorites." stringByAppendingString:accountKey] maximumCount:NSUIntegerMax];
}

- (NSArray *)likedSongs { return self.favorites.songs ?: @[]; }

- (NSUInteger)followedArtistCount {
    if (!self.accountKey.length) return 0;
    NSString *prefix = [NSString stringWithFormat:@"SpotifyFollow.%@.", self.accountKey];
    NSDictionary *preferences = NSUserDefaults.standardUserDefaults.dictionaryRepresentation;
    NSCharacterSet *nonDigits = NSCharacterSet.decimalDigitCharacterSet.invertedSet;
    NSUInteger count = 0;
    for (NSString *key in preferences) {
        if (![key hasPrefix:prefix]) continue;
        NSString *artistID = [key substringFromIndex:prefix.length];
        if (!artistID.length || [artistID rangeOfCharacterFromSet:nonDigits].location != NSNotFound) continue;
        if ([preferences[key] isKindOfClass:NSNumber.class] && [preferences[key] boolValue]) count++;
    }
    return count;
}

- (void)toggleLiked {
    if (!self.item.identifier.length) return;
    if (self.liked) [self.favorites removeSong:self.item];
    else [self.favorites recordSong:self.item];
    self.liked = !self.liked;
    [NSNotificationCenter.defaultCenter postNotificationName:SpotifyLikedSongsDidChangeNotification object:self];
    [self notifyChange];
}

- (NSInteger)nextIndex {
    if (self.queueIndex != NSNotFound && self.queueIndex + 1 < (NSInteger)self.queue.count) return self.queueIndex + 1;
    return self.repeatMode == 1 && self.queue.count ? 0 : NSNotFound;
}

- (NSInteger)previousIndex {
    if (!self.queue.count) return NSNotFound;
    if (self.queueIndex > 0) return self.queueIndex - 1;
    return self.repeatMode == 1 ? self.queue.count - 1 : NSNotFound;
}

- (NSInteger)upcomingIndex { return self.repeatMode == 2 ? self.queueIndex : self.nextIndex; }

- (void)shuffleRemaining {
    NSMutableArray *items = self.queue.mutableCopy;
    NSUInteger start = self.queueIndex + 1;
    for (NSUInteger n = items.count; n > start + 1; n--) {
        [items exchangeObjectAtIndex:n - 1 withObjectAtIndex:start + arc4random_uniform((uint32_t)(n - start))];
    }
    self.queue = items;
    [self notifyChange];
}

- (void)toggleShuffle {
    if (!self.item) return;
    self.shuffled = !self.shuffled;
    if (self.shuffled) [self shuffleRemaining];
    else {
        self.queue = self.originalQueue;
        self.queueIndex = [self.queue indexOfObjectIdenticalTo:self.item];
        [self notifyChange];
    }
}

- (void)cycleRepeat {
    self.repeatMode = (self.repeatMode + 1) % 3;
    [self notifyChange];
}

- (void)recordSelection:(SpotifyMediaItem *)item {
    NSMutableArray<SpotifyMediaItem *> *recent = [NSMutableArray arrayWithObject:item];
    NSString *artist = item.artistName.length ? item.artistName : item.subtitle;
    for (SpotifyMediaItem *previous in self.recentItems) {
        NSString *previousArtist = previous.artistName.length ? previous.artistName : previous.subtitle;
        BOOL sameSong = item.identifier.length && previous.identifier.length
            ? [item.identifier isEqualToString:previous.identifier]
            : [item.title isEqualToString:previous.title] && [artist isEqualToString:previousArtist];
        if (!sameSong) [recent addObject:previous];
    }
    self.recentItems = recent;
}

- (void)loadCurrentItem {
    [self discardSource];
    self.elapsedTime = 0;
    self.duration = 0;
    self.preview = NO;
    self.playbackError = nil;
    NSString *songID = self.item.identifier;
    if (songID.length == 0) {
        [self failWithMessage:@"这首歌暂无可播放音源"];
        return;
    }

    self.wantsPlayback = YES;
    NSUInteger generation = self.sourceGeneration;
    __weak typeof(self) weakSelf = self;
    self.sourceTask = [[SpotifyAPIClient shared] fetchPlaybackURLForSongID:songID completion:^(NSURL *url, BOOL preview, NSError *error) {
        typeof(self) self = weakSelf;
        if (!self || self.sourceGeneration != generation) return;
        self.sourceTask = nil;
        if (!url) {
            NSString *message = [error.domain isEqualToString:@"SpotifyPlaybackSource"]
                ? error.localizedDescription : @"音源加载失败，请重试";
            [self failWithMessage:message];
            return;
        }

        self.preview = preview;
        if (preview) {
            [self preparePreviewAtURL:url generation:generation];
        } else {
            [self preparePlayerItemAtURL:url];
        }
    }];
    [self notifyChange];
}

- (void)preparePreviewAtURL:(NSURL *)url generation:(NSUInteger)generation {
    // Some preview URLs stall when AVPlayer opens them remotely. Prepare the short clip as a temporary file.
    NSURLRequest *request = [NSURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:15];
    __weak typeof(self) weakSelf = self;
    self.sourceTask = [NSURLSession.sharedSession downloadTaskWithRequest:request completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
        NSURL *file = nil;
        NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? [(NSHTTPURLResponse *)response statusCode] : 0;
        NSNumber *size = nil;
        [location getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
        if (!error && status >= 200 && status < 300 && size.unsignedLongLongValue > 0 && size.unsignedLongLongValue <= 8 * 1024 * 1024) {
            NSString *extension = url.pathExtension.length ? url.pathExtension : @"mp3";
            NSURL *temporary = [NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES];
            NSURL *destination = [[temporary URLByAppendingPathComponent:NSUUID.UUID.UUIDString] URLByAppendingPathExtension:extension];
            if ([NSFileManager.defaultManager moveItemAtURL:location toURL:destination error:nil]) file = destination;
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self = weakSelf;
            if (!self || self.sourceGeneration != generation) {
                if (file) [NSFileManager.defaultManager removeItemAtURL:file error:nil];
                return;
            }
            self.sourceTask = nil;
            if (!file) {
                NSLog(@"[SpotifyPlayback] preview request failed (%@/%ld, HTTP %ld)", error.domain, (long)error.code, (long)status);
                [self preparePlayerItemAtURL:url];
                return;
            }
            self.previewFile = file;
            [self preparePlayerItemAtURL:file];
        });
    }];
    [self.sourceTask resume];
}

- (void)preparePlayerItemAtURL:(NSURL *)url {
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:url];
    self.playerItem = item;
    [item addObserver:self forKeyPath:@"status" options:NSKeyValueObservingOptionNew context:SpotifyPlayerItemStatusContext];
    [self.player replaceCurrentItemWithPlayerItem:item];
    [self playerStatusChanged];
}

- (void)removePreviewFile {
    if (!self.previewFile) return;
    [NSFileManager.defaultManager removeItemAtURL:self.previewFile error:nil];
    self.previewFile = nil;
}

- (void)discardSource {
    self.sourceGeneration++;
    self.seekGeneration++;
    [self.sourceTask cancel];
    self.sourceTask = nil;
    self.wantsPlayback = NO;
    self.loading = NO;
    self.bufferingGeneration++;
    self.seeking = NO;
    self.ended = NO;
    self.canSeek = NO;
    [self.player pause];
    [self.playerItem removeObserver:self forKeyPath:@"status" context:SpotifyPlayerItemStatusContext];
    self.playerItem = nil;
    [self.player replaceCurrentItemWithPlayerItem:nil];
    [self removePreviewFile];
}

- (void)stop {
    [self discardSource];
    [self deactivateAudioSession];
    [self notifyChange];
}

- (void)failWithMessage:(NSString *)message {
    [self discardSource];
    [self deactivateAudioSession];
    self.playbackError = message;
    [self notifyChange];
}

- (void)deactivateAudioSession {
    if (!self.audioSessionActive) return;
    [AVAudioSession.sharedInstance setActive:NO withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:nil];
    self.audioSessionActive = NO;
}

- (void)startAudioIfRequested {
    if (!self.wantsPlayback || self.seeking || !self.playerItem || self.playerItem.status == AVPlayerItemStatusFailed) return;
    if (!self.audioSessionActive) {
        AVAudioSession *session = AVAudioSession.sharedInstance;
        if (![session setCategory:AVAudioSessionCategoryPlayback error:nil] ||
            ![session setActive:YES error:nil]) {
            [self failWithMessage:@"无法启动音频，请重试"];
            return;
        }
        self.audioSessionActive = YES;
    }
    [self.player play];
}

- (void)togglePlaying {
    if (!self.item) return;
    if (self.wantsPlayback) {
        if (self.isLoading && !self.canSeek) {
            [self discardSource];
            [self deactivateAudioSession];
        } else {
            self.wantsPlayback = NO;
            [self.player pause];
        }
    } else if (!self.playerItem && !self.sourceTask) {
        [self loadCurrentItem];
        return;
    } else {
        self.wantsPlayback = YES;
        if (self.ended) {
            [self seekToProgress:0];
            if (self.seeking) return;
            [self loadCurrentItem];
            return;
        }
        [self startAudioIfRequested];
    }
    [self notifyChange];
}

- (void)seekToProgress:(float)progress {
    if (!self.canSeek || !isfinite(progress)) return;
    self.ended = NO;
    NSTimeInterval destination = MIN(1, MAX(0, progress)) * self.duration;
    self.elapsedTime = MIN(destination, MAX(0, self.duration - 0.1));
    self.seeking = YES;
    NSUInteger generation = ++self.seekGeneration;
    CMTime target = CMTimeMakeWithSeconds(self.elapsedTime, 600);
    __weak typeof(self) weakSelf = self;
    [self.player seekToTime:target toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero completionHandler:^(BOOL finished) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) self = weakSelf;
            if (!self || self.seekGeneration != generation) return;
            self.seeking = NO;
            [self startAudioIfRequested];
            [self updateProgressWithTime:self.player.currentTime];
            [self notifyChange];
        });
    }];
    [self notifyChange];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != SpotifyPlayerItemStatusContext && context != SpotifyPlayerStatusContext) {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        return;
    }
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) self = weakSelf;
        if (!self) return;
        if (context == SpotifyPlayerItemStatusContext) {
            if (object == self.playerItem) [self playerStatusChanged];
        } else {
            [self notifyIfTransportChanged];
        }
    });
}

- (void)playerStatusChanged {
    if (self.playerItem.status == AVPlayerItemStatusFailed) {
        NSError *error = self.playerItem.error;
        NSLog(@"[SpotifyPlayback] player item failed (%@/%ld)", error.domain, (long)error.code);
        [self failWithMessage:@"音频播放失败，请重试"];
        return;
    }
    [self updateProgressWithTime:self.player.currentTime];
    [self startAudioIfRequested];
    [self notifyChange];
}

- (void)updateProgressWithTime:(CMTime)time {
    if (!self.playerItem || self.seeking || self.ended) return;
    NSTimeInterval duration = CMTimeGetSeconds(self.playerItem.duration);
    BOOL canSeek = self.playerItem.status == AVPlayerItemStatusReadyToPlay && isfinite(duration) && duration > 0;
    NSTimeInterval elapsed = CMTimeGetSeconds(time);
    if (!isfinite(elapsed) || elapsed < 0) elapsed = 0;
    if (canSeek) elapsed = MIN(elapsed, duration);
    else duration = 0;
    if (self.elapsedTime == elapsed && self.duration == duration && self.canSeek == canSeek) return;
    self.elapsedTime = elapsed;
    self.duration = duration;
    self.canSeek = canSeek;
    [self notifyChange];
}

- (void)didFinishItem:(NSNotification *)notification {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) self = weakSelf;
        if (!self || notification.object != self.playerItem || self.seeking) return;
        if (self.wantsPlayback && self.upcomingIndex != NSNotFound) {
            [self playAtIndex:self.upcomingIndex];
            return;
        }
        self.wantsPlayback = NO;
        self.ended = YES;
        if (self.duration > 0) self.elapsedTime = self.duration;
        [self.player pause];
        [self deactivateAudioSession];
        [self notifyChange];
    });
}

- (void)didFailToFinishItem:(NSNotification *)notification {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) self = weakSelf;
        if (self && notification.object == self.playerItem) [self failWithMessage:@"音频播放失败，请重试"];
    });
}

- (void)audioInterrupted:(NSNotification *)notification {
    if ([notification.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue] != AVAudioSessionInterruptionTypeBegan) return;
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) self = weakSelf;
        self.audioSessionActive = NO;
        [self pauseForAudioChange];
    });
}

- (void)audioRouteChanged:(NSNotification *)notification {
    if ([notification.userInfo[AVAudioSessionRouteChangeReasonKey] unsignedIntegerValue] != AVAudioSessionRouteChangeReasonOldDeviceUnavailable) return;
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        [weakSelf pauseForAudioChange];
    });
}

- (void)pauseForAudioChange {
    if (!self.wantsPlayback) return;
    self.wantsPlayback = NO;
    [self.player pause];
    [self notifyChange];
}

- (void)notifyIfTransportChanged {
    BOOL actualPlayback = self.wantsPlayback && self.player.timeControlStatus == AVPlayerTimeControlStatusPlaying;
    BOOL loading = self.wantsPlayback && !actualPlayback && !self.playbackError;
    if (self.isPlaying != actualPlayback || self.isLoading != loading) [self notifyChange];
}

- (void)notifyChange {
    self.playing = self.wantsPlayback && self.player.timeControlStatus == AVPlayerTimeControlStatusPlaying;
    BOOL loading = self.wantsPlayback && !self.isPlaying && !self.playbackError;
    if (self.isLoading != loading) {
        self.loading = loading;
        NSUInteger generation = ++self.bufferingGeneration;
        if (loading) [self scheduleBufferingTimeoutForGeneration:generation];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:SpotifyPlaybackStateDidChangeNotification object:self];
}

- (void)scheduleBufferingTimeoutForGeneration:(NSUInteger)generation {
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 25 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        typeof(self) self = weakSelf;
        if (self && self.isLoading && self.bufferingGeneration == generation) {
            [self failWithMessage:@"音源加载超时，请重试"];
        }
    });
}

@end

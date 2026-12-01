#import "SpotifyImageLoader.h"
#import "SpotifyDiskCache.h"

typedef void (^SpotifyImageCompletion)(UIImage * _Nullable image);

@interface SpotifyImageLoader ()
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSMutableArray<SpotifyImageCompletion> *> *pending;
@property (nonatomic, strong) NSCache<NSString *, UIImage *> *cache;
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) SpotifyDiskCache *diskCache;
@property (nonatomic, strong) dispatch_queue_t diskQueue;
@end

@implementation SpotifyImageLoader

+ (instancetype)shared {
    static SpotifyImageLoader *loader;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        loader = [[SpotifyImageLoader alloc] init];
    });
    return loader;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _pending = [NSMutableDictionary dictionary];
        _cache = [[NSCache alloc] init];
        _cache.countLimit = 200;
        _diskCache = [[SpotifyDiskCache alloc] initWithDirectoryName:@"SpotifyArtwork-v1" byteLimit:64 * 1024 * 1024];
        _diskQueue = dispatch_queue_create("spotify.artwork-cache", DISPATCH_QUEUE_SERIAL);
        NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
        config.timeoutIntervalForRequest = 20;
        _session = [NSURLSession sessionWithConfiguration:config];
    }
    return self;
}

- (void)loadImageWithURL:(NSString *)url completion:(void (^)(UIImage * _Nullable))completion {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self loadImageWithURL:url completion:completion]; });
        return;
    }
    if (![url isKindOfClass:NSString.class] || url.length == 0) {
        completion(nil);
        return;
    }
    NSString *normalized = url;
    if ([normalized hasPrefix:@"http://"]) {
        normalized = [@"https://" stringByAppendingString:[normalized substringFromIndex:7]];
    }
    UIImage *cached = [self.cache objectForKey:normalized];
    if (cached) {
        completion(cached);
        return;
    }
    NSURL *imageURL = [NSURL URLWithString:normalized];
    if (!imageURL.host.length || ![imageURL.scheme.lowercaseString isEqualToString:@"https"]) {
        completion(nil);
        return;
    }
    NSMutableArray<SpotifyImageCompletion> *callbacks = self.pending[normalized];
    if (callbacks) {
        [callbacks addObject:[completion copy]];
        return;
    }
    self.pending[normalized] = [NSMutableArray arrayWithObject:[completion copy]];
    dispatch_async(self.diskQueue, ^{
        NSTimeInterval age = 0;
        NSData *data = [self.diskCache dataForKey:normalized age:&age];
        UIImage *diskImage = data.length ? [UIImage imageWithData:data] : nil;
        if (diskImage && age < 30 * 24 * 60 * 60) {
            NSLog(@"[SpotifyImage] disk HIT %@", normalized);
            [self finishImage:diskImage forKey:normalized];
            return;
        }
        [self downloadImageAtURL:imageURL key:normalized fallback:diskImage];
    });
}

- (void)finishImage:(UIImage * _Nullable)image forKey:(NSString *)key {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (image) [self.cache setObject:image forKey:key];
        NSArray<SpotifyImageCompletion> *handlers = self.pending[key];
        [self.pending removeObjectForKey:key];
        for (SpotifyImageCompletion handler in handlers) handler(image);
    });
}

- (void)downloadImageAtURL:(NSURL *)imageURL key:(NSString *)normalized fallback:(UIImage * _Nullable)diskImage {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:imageURL];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://msapi.awup.cn/" forHTTPHeaderField:@"Referer"];
    NSLog(@"[SpotifyImage] GET %@", normalized);
    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? [(NSHTTPURLResponse *)response statusCode] : -1;
        NSLog(@"[SpotifyImage] status=%ld bytes=%lu error=%@", (long)status, (unsigned long)data.length, error.localizedDescription ?: @"nil");
        UIImage *image = nil;
        if (status == 200 && data.length > 0 && !error) {
            image = [UIImage imageWithData:data];
        }
        if (image) {
            dispatch_async(self.diskQueue, ^{ [self.diskCache storeData:data forKey:normalized]; });
        }
        [self finishImage:image ?: diskImage forKey:normalized];
    }];
    [task resume];
}

- (void)loadThumbnailWithURL:(NSString *)url pixelSize:(NSUInteger)size
                 completion:(SpotifyImageCompletion)completion {
    NSURLComponents *components = [NSURLComponents componentsWithString:url];
    NSDictionary *mirrors = @{@"p1.music.126.net":@"p3.music.126.net", @"p2.music.126.net":@"p4.music.126.net"};
    NSString *alternateHost = mirrors[components.host.lowercaseString ?: @""];
    if (!alternateHost || !size) {
        [self loadImageWithURL:url completion:completion];
        return;
    }

    if (!components.percentEncodedQuery.length) {
        NSString *dimensions = [NSString stringWithFormat:@"%luy%lu", (unsigned long)size, (unsigned long)size];
        components.queryItems = @[[NSURLQueryItem queryItemWithName:@"param" value:dimensions]];
    }
    NSString *primary = components.URL.absoluteString ?: url;
    components.host = alternateHost;
    NSString *alternate = components.URL.absoluteString ?: primary;
    __block BOOL completed = NO;
    __block NSUInteger pending = 2;
    SpotifyImageCompletion finish = ^(UIImage *image) {
        if (completed) return;
        pending--;
        if (image) {
            completed = YES;
            completion(image);
        } else if (!pending) {
            completed = YES;
            if ([primary isEqualToString:url]) completion(nil);
            else [self loadImageWithURL:url completion:completion];
        }
    };
    [self loadImageWithURL:primary completion:finish];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!completed) [self loadImageWithURL:alternate completion:finish];
    });
}

@end

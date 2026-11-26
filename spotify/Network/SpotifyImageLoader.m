#import "SpotifyImageLoader.h"

@interface SpotifyImageLoader ()
@property (nonatomic, strong) NSCache<NSString *, UIImage *> *cache;
@property (nonatomic, strong) NSURLSession *session;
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
        _cache = [[NSCache alloc] init];
        _cache.countLimit = 200;
        NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
        config.timeoutIntervalForRequest = 20;
        _session = [NSURLSession sessionWithConfiguration:config];
    }
    return self;
}

- (void)loadImageWithURL:(NSString *)url completion:(void (^)(UIImage * _Nullable))completion {
    if (url.length == 0) {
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
    if (!imageURL) {
        completion(nil);
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:imageURL];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://msapi.awup.cn/" forHTTPHeaderField:@"Referer"];
    NSLog(@"[SpotifyImage] GET %@", normalized);
    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? [(NSHTTPURLResponse *)response statusCode] : -1;
        NSLog(@"[SpotifyImage] status=%ld bytes=%lu error=%@", (long)status, (unsigned long)data.length, error.localizedDescription ?: @"nil");
        UIImage *image = nil;
        if (data.length > 0 && !error) {
            image = [UIImage imageWithData:data];
        }
        if (image) {
            [self.cache setObject:image forKey:normalized];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(image);
        });
    }];
    [task resume];
}

@end

#import "SpotifyCoverView.h"
#import "Masonry.h"
#import "SpotifyImageLoader.h"

@interface SpotifyCoverView ()
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) CAGradientLayer *gradientLayer;
@property (nonatomic, strong) CAShapeLayer *circleLayer1;
@property (nonatomic, strong) CAShapeLayer *circleLayer2;
@property (nonatomic, strong) UIImageView *symbolView;
@property (nonatomic, assign) BOOL hasCoverImage;
@property (nonatomic, assign) BOOL artistPortrait;
@property (nonatomic, copy) NSString *currentURL;
@end

static NSString *CoverImageForTitle(NSString *title) {
    if (title.length == 0) return nil;
    static NSDictionary<NSString *, NSString *> *map;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        map = @{
            @"每日精选": @"cover_daily",
            @"华语流行": @"cover_chinese",
            @"Lo-Fi 学习": @"cover_lofi",
            @"深夜电台": @"cover_night",
            @"通勤路上": @"cover_commute",
            @"周末放松": @"cover_weekend",
            @"为你推荐": @"cover_foryou",
            @"Discover Weekly": @"cover_discover",
            @"Release Radar": @"cover_release",
            @"时光机": @"cover_time",
            @"心情歌单": @"cover_mood",
            @"专注模式": @"cover_focus",
            @"全球热门 50": @"cover_global",
            @"华语热歌": @"cover_chinese",
            @"我喜欢的音乐": @"cover_liked",
            @"Taylor Swift": @"cover_taylor",
            @"周杰伦": @"cover_chinese",
            @"The Weeknd": @"cover_weeknd",
            @"Billie Eilish": @"cover_billie",
            @"陈奕迅": @"cover_eason",
            @"海岸线": @"cover_release",
            @"晚风经过": @"cover_commute",
            @"凌晨四点": @"cover_night"
        };
    });
    return map[title];
}

@implementation SpotifyCoverView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.layer.cornerRadius = 4;
        self.layer.masksToBounds = YES;
        self.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1];

        _imageView = [[UIImageView alloc] init];
        _imageView.contentMode = UIViewContentModeScaleAspectFill;
        _imageView.clipsToBounds = YES;
        [self addSubview:_imageView];

        _gradientLayer = [CAGradientLayer layer];
        _gradientLayer.startPoint = CGPointMake(0, 0);
        _gradientLayer.endPoint = CGPointMake(1, 1);
        [self.layer addSublayer:_gradientLayer];

        _circleLayer1 = [CAShapeLayer layer];
        _circleLayer1.fillColor = [UIColor colorWithWhite:1 alpha:0.10].CGColor;
        [self.layer addSublayer:_circleLayer1];

        _circleLayer2 = [CAShapeLayer layer];
        _circleLayer2.fillColor = [UIColor colorWithWhite:0 alpha:0.18].CGColor;
        [self.layer addSublayer:_circleLayer2];

        _symbolView = [[UIImageView alloc] init];
        _symbolView.tintColor = [UIColor colorWithWhite:1 alpha:0.92];
        _symbolView.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:_symbolView];

        [_imageView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self);
        }];
        [_symbolView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerX.equalTo(self);
            make.centerY.equalTo(self);
            make.width.equalTo(self).multipliedBy(0.34);
            make.height.equalTo(self.symbolView.mas_width);
        }];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.artistPortrait) self.layer.cornerRadius = CGRectGetWidth(self.bounds) / 2;
    self.gradientLayer.frame = self.bounds;

    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    UIBezierPath *p1 = [UIBezierPath bezierPathWithArcCenter:CGPointMake(w * 0.78, h * 0.22)
                                                     radius:w * 0.36
                                                 startAngle:0
                                                   endAngle:M_PI * 2
                                                  clockwise:YES];
    self.circleLayer1.path = p1.CGPath;

    UIBezierPath *p2 = [UIBezierPath bezierPathWithArcCenter:CGPointMake(w * 0.18, h * 0.86)
                                                     radius:w * 0.30
                                                 startAngle:0
                                                   endAngle:M_PI * 2
                                                  clockwise:YES];
    self.circleLayer2.path = p2.CGPath;

    self.symbolView.hidden = self.symbolHidden || self.hasCoverImage;
}

- (void)configureWithColors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol {
    [self configureWithColors:colors symbol:symbol title:nil];
}

- (void)configureWithColors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol title:(NSString *)title {
    [self applyArtworkName:CoverImageForTitle(title) colors:colors symbol:symbol];
}

- (void)configureWithArtworkName:(NSString *)artworkName colors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol {
    self.currentURL = nil;
    if (self.artistPortrait) self.layer.cornerRadius = 4;
    self.artistPortrait = NO;
    [self applyArtworkName:artworkName colors:colors symbol:symbol];
}

- (void)applyArtworkName:(NSString *)imageName colors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol {
    UIImage *image = imageName ? [UIImage imageNamed:imageName] : nil;
    self.hasCoverImage = image != nil;
    self.imageView.image = image;
    if (image && self.artworkDidChange) self.artworkDidChange(image);

    self.gradientLayer.hidden = self.hasCoverImage;
    self.circleLayer1.hidden = self.hasCoverImage;
    self.circleLayer2.hidden = self.hasCoverImage;
    self.symbolView.hidden = self.hasCoverImage || self.symbolHidden;

    if (!self.hasCoverImage) {
        self.gradientLayer.colors = @[
            (id)(colors.firstObject ?: [UIColor darkGrayColor]).CGColor,
            (id)(colors.lastObject ?: [UIColor blackColor]).CGColor
        ];
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightSemibold];
        self.symbolView.image = [UIImage systemImageNamed:symbol ?: @"music.note" withConfiguration:config];
    }
}


- (void)configureWithItem:(SpotifyMediaItem *)item {
    if (self.artistPortrait && item.itemType != SpotifyMediaItemTypeArtist) self.layer.cornerRadius = 0;
    self.artistPortrait = item.itemType == SpotifyMediaItemTypeArtist;
    [self setNeedsLayout];
    NSLog(@"[Cover] %@ coverURL=%@", item.title, item.coverURL);
    self.currentURL = item.coverURL ?: @"";
    if (item.coverURL.length > 0) {
        [self applyFallbackWithItem:item];
        __weak typeof(self) weakSelf = self;
        [[SpotifyImageLoader shared] loadImageWithURL:item.coverURL completion:^(UIImage *image) {
            if (![weakSelf.currentURL isEqualToString:item.coverURL]) return;
            if (image) {
                weakSelf.hasCoverImage = YES;
                weakSelf.imageView.image = image;
                if (weakSelf.artworkDidChange) weakSelf.artworkDidChange(image);
                weakSelf.gradientLayer.hidden = YES;
                weakSelf.circleLayer1.hidden = YES;
                weakSelf.circleLayer2.hidden = YES;
                weakSelf.symbolView.hidden = YES;
                return;
            }
            [weakSelf applyFallbackWithItem:item];
        }];
    } else {
        [self applyFallbackWithItem:item];
    }
}

- (void)applyFallbackWithItem:(SpotifyMediaItem *)item {
    self.hasCoverImage = NO;
    self.imageView.image = nil;
    self.gradientLayer.hidden = NO;
    self.circleLayer1.hidden = NO;
    self.circleLayer2.hidden = NO;
    self.symbolView.hidden = self.symbolHidden;
    [self configureWithColors:item.colors symbol:item.symbolName title:item.title];
}

@end

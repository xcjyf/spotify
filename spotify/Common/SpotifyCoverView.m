#import "SpotifyCoverView.h"
#import "Masonry.h"
#import "SpotifyImageLoader.h"

@interface SpotifyCoverView ()
@property (nonatomic, strong) UIImageView *imageView;//封面图片
@property (nonatomic, strong) CAGradientLayer *gradientLayer;//没有图片情况下的占位符
@property (nonatomic, strong) UIImageView *symbolView;//占位符中间的小图标
@property (nonatomic, assign) BOOL hasCoverImage;//真正的封面是否展示出来
@property (nonatomic, assign) BOOL artistPortrait;//占是的是否是歌手头像，是的话设成圆角，不是的话为方形
@property (nonatomic, copy) NSString *currentURL;//存当前封面的地址
@end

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
    if (self.artistPortrait) {
        self.layer.cornerRadius = CGRectGetWidth(self.bounds) / 2;
    }
    self.gradientLayer.frame = self.bounds;

    self.symbolView.hidden = self.symbolHidden || self.hasCoverImage;
}

- (void)configureWithColors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol {
    self.currentURL = nil;
    if (self.artistPortrait) self.layer.cornerRadius = 4;
    self.artistPortrait = NO;
    [self showPlaceholderWithColors:colors symbol:symbol];
}

- (void)configureWithItem:(SpotifyMediaItem *)item {
    [self configureWithItem:item thumbnailPixelSize:0];
}

- (void)configureWithItem:(SpotifyMediaItem *)item thumbnailPixelSize:(NSUInteger)size {
    if (self.artistPortrait && item.itemType != SpotifyMediaItemTypeArtist) {
        self.layer.cornerRadius = 0;
    }
    self.artistPortrait = item.itemType == SpotifyMediaItemTypeArtist;
    [self setNeedsLayout];

    NSString *url = item.coverURL;
    self.currentURL = url;
    [self showPlaceholderWithColors:item.colors symbol:item.symbolName];
    if (!url.length) return;

    __weak typeof(self) weakSelf = self;
    void (^showArtwork)(UIImage *) = ^(UIImage *image) {
        typeof(self) self = weakSelf;
        if (!image || ![self.currentURL isEqualToString:url]) return;

        self.hasCoverImage = YES;
        self.imageView.image = image;
        self.gradientLayer.hidden = YES;
        self.symbolView.hidden = YES;
        if (self.artworkDidChange) self.artworkDidChange(image);
    };
    SpotifyImageLoader *loader = [SpotifyImageLoader shared];
    if (size) [loader loadThumbnailWithURL:url pixelSize:size completion:showArtwork];
    else [loader loadImageWithURL:url completion:showArtwork];
}

- (void)showPlaceholderWithColors:(NSArray<UIColor *> *)colors symbol:(NSString *)symbol {
    self.hasCoverImage = NO;
    self.imageView.image = nil;
    self.gradientLayer.hidden = NO;
    self.symbolView.hidden = self.symbolHidden;
    self.gradientLayer.colors = @[
        (id)(colors.firstObject ?: UIColor.darkGrayColor).CGColor,
        (id)(colors.lastObject ?: UIColor.blackColor).CGColor
    ];
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightSemibold];
    self.symbolView.image = [UIImage systemImageNamed:symbol ?: @"music.note" withConfiguration:config];
}

@end

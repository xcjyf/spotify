#import "SpotifyCategoryCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyCategoryCell ()
@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *artBacking;
@property (nonatomic, strong) SpotifyCoverView *artView;
@end

@implementation SpotifyCategoryCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.contentView.clipsToBounds = YES;
    self.contentView.layer.cornerRadius = 9;
    self.contentView.layer.cornerCurve = kCACornerCurveContinuous;
    _backgroundGradient = [CAGradientLayer layer];
    _backgroundGradient.startPoint = CGPointMake(0, 0.15);
    _backgroundGradient.endPoint = CGPointMake(1, 0.9);
    [self.contentView.layer insertSublayer:_backgroundGradient atIndex:0];

    _artBacking = [UIView new];
    _artBacking.layer.cornerRadius = 5;
    _artBacking.transform = CGAffineTransformMakeRotation(M_PI / 18.0);
    [self.contentView addSubview:_artBacking];

    _artView = [SpotifyCoverView new];
    _artView.layer.cornerRadius = 5;
    _artView.transform = CGAffineTransformMakeRotation(M_PI / 7.5);
    [self.contentView addSubview:_artView];

    _titleLabel = [UILabel new];
    _titleLabel.font = [SpotifyTheme boldTitle:19];
    _titleLabel.textColor = [SpotifyTheme textPrimary];
    _titleLabel.adjustsFontSizeToFitWidth = YES;
    _titleLabel.minimumScaleFactor = 0.75;
    [self.contentView addSubview:_titleLabel];

    [_artView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.contentView).offset(9);
        make.bottom.equalTo(self.contentView).offset(17);
        make.height.equalTo(self.contentView.mas_height).multipliedBy(0.99);
        make.width.equalTo(self.artView.mas_height);
    }];
    [_artBacking mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self.artView).offset(-7);
        make.centerY.equalTo(self.artView).offset(-4);
        make.size.equalTo(self.artView);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.equalTo(self.contentView).offset(11);
        make.right.lessThanOrEqualTo(self.artView.mas_left).offset(5);
    }];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.backgroundGradient.frame = self.contentView.bounds;
}

- (void)configureWithItem:(SpotifyMediaItem *)item {
    UIColor *base = item.colors.firstObject ?: [SpotifyTheme surface];
    UIColor *highlight = [base colorWithAlphaComponent:0.5];
    UIColor *shade = item.colors.lastObject ?: base;
    self.backgroundGradient.colors = @[(id)base.CGColor, (id)shade.CGColor];
    self.artBacking.backgroundColor = [UIColor colorWithWhite:1 alpha:0.21];
    UIColor *placeholder = [UIColor colorWithWhite:0.08 alpha:1];
    SpotifyMediaItem *artwork = [SpotifyMediaItem itemWithTitle:item.title subtitle:@"" symbol:item.symbolName
                                                        colors:@[shade, placeholder]];
    artwork.coverURL = item.coverURL;
    self.artView.layer.borderWidth = 1;
    self.artView.layer.borderColor = highlight.CGColor;
    [self.artView configureWithItem:artwork thumbnailPixelSize:288];
    self.titleLabel.text = item.title;
    self.accessibilityLabel = item.title;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.contentView.alpha = highlighted ? 0.72 : 1;
}

@end

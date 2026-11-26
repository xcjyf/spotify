#import "SpotifyCategoryCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyCategoryCell ()
@property (nonatomic, strong) SpotifyCoverView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIImageView *artView;
@end

@implementation SpotifyCategoryCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.clipsToBounds = YES;
        self.contentView.layer.cornerRadius = 8;
        _coverView = [[SpotifyCoverView alloc] init];
        _coverView.symbolHidden = YES;
        _coverView.layer.cornerRadius = 8;
        [self.contentView addSubview:_coverView];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightHeavy];
        _titleLabel.textColor = [SpotifyTheme textPrimary];
        [self.contentView addSubview:_titleLabel];

        _artView = [[UIImageView alloc] init];
        _artView.tintColor = [UIColor colorWithWhite:1 alpha:0.88];
        _artView.contentMode = UIViewContentModeScaleAspectFill;
        _artView.clipsToBounds = YES;
        _artView.layer.cornerRadius = 4;
        _artView.transform = CGAffineTransformMakeRotation(M_PI / 9);
        [self.contentView addSubview:_artView];

        [_coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self.contentView);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.contentView).offset(12);
            make.top.equalTo(self.contentView).offset(12);
            make.right.lessThanOrEqualTo(self.contentView).offset(-10);
        }];
        [_artView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self.contentView).offset(-3);
            make.bottom.equalTo(self.contentView).offset(9);
            make.width.height.mas_equalTo(68);
        }];
    }
    return self;
}

- (void)configureWithItem:(SpotifyMediaItem *)item {
    self.coverView.hidden = item.artworkNames.count > 0;
    self.contentView.backgroundColor = item.colors.firstObject;
    if (!self.coverView.hidden) [self.coverView configureWithItem:item];
    self.titleLabel.text = item.title;
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:34 weight:UIImageSymbolWeightBold];
    NSDictionary<NSString *, NSString *> *covers = @{
        @"流行": @"cover_weeknd", @"嘻哈": @"cover_global", @"摇滚": @"cover_release",
        @"华语": @"cover_chinese", @"电子": @"cover_commute", @"播客": @"cover_night",
        @"R&B": @"cover_mood", @"健身": @"cover_focus"
    };
    NSString *asset = item.artworkNames.firstObject ?: covers[item.title];
    UIImage *cover = asset ? [UIImage imageNamed:asset] : nil;
    self.artView.image = cover ?: [UIImage systemImageNamed:item.symbolName withConfiguration:config];
    self.accessibilityLabel = item.title;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.isAccessibilityElement = YES;
}

@end

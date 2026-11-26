#import "SpotifyHomeTrackCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyHomeTrackCell ()
@property (nonatomic, strong) SpotifyCoverView *artwork;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@end

@implementation SpotifyHomeTrackCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) [self setupContent];
    return self;
}

- (void)setupContent {
    self.artwork = [[SpotifyCoverView alloc] init];
    [self.contentView addSubview:self.artwork];

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.font = [SpotifyTheme body:17];
    self.titleLabel.textColor = [SpotifyTheme textPrimary];

    self.artistLabel = [[UILabel alloc] init];
    self.artistLabel.font = [SpotifyTheme body:14];
    self.artistLabel.textColor = [SpotifyTheme textSecondary];

    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[self.titleLabel, self.artistLabel]];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 4;
    [self.contentView addSubview:labels];

    UIImageView *more = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"ellipsis"]];
    more.tintColor = [SpotifyTheme textSecondary];
    more.contentMode = UIViewContentModeCenter;
    more.transform = CGAffineTransformMakeRotation(M_PI_2);
    [self.contentView addSubview:more];

    [self.artwork mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(self.contentView);
        make.width.height.mas_equalTo(56);
    }];
    [more mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.contentView);
        make.centerY.equalTo(self.contentView);
        make.width.height.mas_equalTo(28);
    }];
    [labels mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.artwork.mas_right).offset(12);
        make.right.equalTo(more.mas_left).offset(-8);
        make.centerY.equalTo(self.contentView);
    }];
}

- (void)configureWithItem:(SpotifyMediaItem *)item {
    [self.artwork configureWithItem:item];
    self.titleLabel.text = item.title;
    self.artistLabel.text = item.artistName.length ? item.artistName : item.subtitle;
}

@end

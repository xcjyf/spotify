#import "SpotifyMediaCardCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyMediaCardCell ()
@property (nonatomic, strong) SpotifyCoverView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@end

@implementation SpotifyMediaCardCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _coverView = [[SpotifyCoverView alloc] init];
        [self.contentView addSubview:_coverView];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        _titleLabel.textColor = [SpotifyTheme textPrimary];
        _titleLabel.numberOfLines = 1;
        [self.contentView addSubview:_titleLabel];

        _subtitleLabel = [[UILabel alloc] init];
        _subtitleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
        _subtitleLabel.textColor = [SpotifyTheme textSecondary];
        _subtitleLabel.numberOfLines = 2;
        [self.contentView addSubview:_subtitleLabel];

        [_coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.right.equalTo(self.contentView);
            make.height.equalTo(self.coverView.mas_width);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.coverView.mas_bottom).offset(7);
            make.left.right.equalTo(self.contentView);
        }];
        [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.titleLabel.mas_bottom).offset(2);
            make.left.right.equalTo(self.contentView);
        }];
    }
    return self;
}

- (void)configureWithItem:(SpotifyMediaItem *)item {
    [self.coverView configureWithItem:item];
    self.titleLabel.text = item.title;
    self.subtitleLabel.text = item.subtitle;
}

@end

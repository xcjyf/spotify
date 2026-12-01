#import "SpotifyLibraryCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyLibraryCell ()
@property (nonatomic, strong) SpotifyCoverView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@end

@implementation SpotifyLibraryCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [SpotifyTheme background];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _coverView = [[SpotifyCoverView alloc] init];
        [self.contentView addSubview:_coverView];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
        _titleLabel.textColor = [SpotifyTheme textPrimary];
        [self.contentView addSubview:_titleLabel];

        _subtitleLabel = [[UILabel alloc] init];
        _subtitleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
        _subtitleLabel.textColor = [SpotifyTheme textSecondary];
        [self.contentView addSubview:_subtitleLabel];

        [_coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.contentView).offset(16);
            make.centerY.equalTo(self.contentView);
            make.width.height.mas_equalTo(56);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverView.mas_right).offset(12);
            make.right.equalTo(self.contentView).offset(-16);
            make.centerY.equalTo(self.contentView).offset(-10);
        }];
        [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.equalTo(self.titleLabel);
            make.top.equalTo(self.titleLabel.mas_bottom).offset(3);
        }];
    }
    return self;
}

- (void)configureWithItem:(SpotifyMediaItem *)item {
    [self.coverView configureWithItem:item];
    self.titleLabel.text = item.title;
    self.subtitleLabel.text = item.subtitle;
    self.titleLabel.textColor = [SpotifyTheme textPrimary];
}

- (void)configureQueueItem:(SpotifyMediaItem *)item current:(BOOL)current {
    [self configureWithItem:item];
    self.subtitleLabel.text = item.artistName.length ? item.artistName : item.subtitle;
    if (current) self.titleLabel.textColor = [SpotifyTheme accent];
}

@end

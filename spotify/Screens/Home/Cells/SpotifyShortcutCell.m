#import "SpotifyShortcutCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyShortcutCell ()
@property (nonatomic, strong) SpotifyCoverView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@end

@implementation SpotifyShortcutCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.backgroundColor = [SpotifyTheme surfaceHighlight];
        self.contentView.layer.cornerRadius = 4;
        self.contentView.layer.masksToBounds = YES;

        _coverView = [[SpotifyCoverView alloc] init];
        _coverView.layer.cornerRadius = 0;
        [self.contentView addSubview:_coverView];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        _titleLabel.textColor = [SpotifyTheme textPrimary];
        _titleLabel.numberOfLines = 2;
        [self.contentView addSubview:_titleLabel];

        [_coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.top.bottom.equalTo(self.contentView);
            make.width.equalTo(self.contentView.mas_height);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverView.mas_right).offset(10);
            make.right.equalTo(self.contentView).offset(-8);
            make.centerY.equalTo(self.contentView);
        }];
    }
    return self;
}

- (void)configureWithItem:(SpotifyMediaItem *)item {
    [self.coverView configureWithItem:item thumbnailPixelSize:180];
    self.titleLabel.text = item.title;
}

@end

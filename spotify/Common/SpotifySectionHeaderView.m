#import "SpotifySectionHeaderView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifySectionHeaderView ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@end

@implementation SpotifySectionHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
        _titleLabel.textColor = [SpotifyTheme textPrimary];
        [self addSubview:_titleLabel];

        _subtitleLabel = [[UILabel alloc] init];
        _subtitleLabel.font = [SpotifyTheme body:14];
        _subtitleLabel.textColor = [SpotifyTheme textSecondary];
        _subtitleLabel.hidden = YES;
        [self addSubview:_subtitleLabel];
        [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self);
            make.right.lessThanOrEqualTo(self);
            make.bottom.equalTo(self.titleLabel.mas_top).offset(-4);
        }];

        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self);
            make.bottom.equalTo(self).offset(-8);
        }];
    }
    return self;
}

- (void)configureWithTitle:(NSString *)title {
    [self configureWithTitle:title prominent:NO];
}

- (void)configureWithTitle:(NSString *)title prominent:(BOOL)prominent {
    self.subtitleLabel.hidden = YES;
    self.titleLabel.text = title;
    self.titleLabel.font = [SpotifyTheme title:prominent ? 28 : 22];
    self.titleLabel.accessibilityTraits |= UIAccessibilityTraitHeader;
    [self.titleLabel mas_updateConstraints:^(MASConstraintMaker *make) {
        make.bottom.equalTo(self).offset(prominent ? -20 : -8);
    }];
}

- (void)configureWithTitle:(NSString *)title subtitle:(NSString *)subtitle {
    [self configureWithTitle:title prominent:NO];
    self.subtitleLabel.text = subtitle;
    self.subtitleLabel.hidden = subtitle.length == 0;
}

@end

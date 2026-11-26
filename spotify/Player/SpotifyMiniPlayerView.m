#import "SpotifyMiniPlayerView.h"
#import "SpotifyPlaybackState.h"
#import "SpotifyTheme.h"
#import "SpotifyCoverView.h"
#import "SpotifyNowPlayingViewController.h"
#import "Masonry.h"

@interface SpotifyMiniPlayerView ()
@property (nonatomic, strong) SpotifyMediaItem *item;
@property (nonatomic, strong) UIView *progressLine;
@property (nonatomic, strong) UIControl *infoControl;
@property (nonatomic, strong) SpotifyCoverView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIButton *playButton;
@property (nonatomic, strong) SpotifyPlaybackState *playbackState;
@end

@implementation SpotifyMiniPlayerView

- (instancetype)initWithPlaybackState:(SpotifyPlaybackState *)playbackState {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _playbackState = playbackState;
        self.backgroundColor = [SpotifyTheme surface];

        UIView *track = [[UIView alloc] init];
        track.backgroundColor = [UIColor colorWithWhite:1 alpha:0.25];
        [self addSubview:track];
        [track mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.bottom.equalTo(self);
            make.height.mas_equalTo(2);
        }];
        _progressLine = [[UIView alloc] init];
        _progressLine.backgroundColor = [UIColor colorWithWhite:1 alpha:0.85];
        [self addSubview:_progressLine];

        _infoControl = [[UIControl alloc] init];
        [_infoControl addTarget:self action:@selector(infoTapped) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_infoControl];

        _coverView = [[SpotifyCoverView alloc] init];
        _coverView.userInteractionEnabled = NO;
        [_infoControl addSubview:_coverView];

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
        _titleLabel.textColor = [SpotifyTheme textPrimary];
        _titleLabel.numberOfLines = 1;
        [_infoControl addSubview:_titleLabel];

        _subtitleLabel = [[UILabel alloc] init];
        _subtitleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
        _subtitleLabel.textColor = [SpotifyTheme textSecondary];
        _subtitleLabel.numberOfLines = 1;
        [_infoControl addSubview:_subtitleLabel];

        _playButton = [UIButton buttonWithType:UIButtonTypeSystem];
        _playButton.accessibilityIdentifier = @"spotify.miniPlayer.play";
        _playButton.tintColor = [SpotifyTheme textPrimary];
        [_playButton setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
        [_playButton addTarget:self action:@selector(togglePlay) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_playButton];

        [_playButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self).offset(-4);
            make.centerY.equalTo(self);
            make.width.height.mas_equalTo(44);
        }];
        [_infoControl mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.top.bottom.equalTo(self);
            make.right.equalTo(self.playButton.mas_left).offset(-8);
        }];
        [_coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.infoControl).offset(8);
            make.centerY.equalTo(self.infoControl);
            make.width.height.mas_equalTo(44);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverView.mas_right).offset(10);
            make.right.equalTo(self.infoControl).offset(-4);
            make.top.equalTo(self.infoControl).offset(12);
        }];
        [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.equalTo(self.titleLabel);
            make.top.equalTo(self.titleLabel.mas_bottom).offset(2);
        }];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshPlayback:)
                                                     name:SpotifyPlaybackStateDidChangeNotification object:playbackState];
        [self refreshPlayback:nil];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width * self.playbackState.progress;
    self.progressLine.frame = CGRectMake(0, self.bounds.size.height - 2, width, 2);
}

- (void)refreshPlayback:(NSNotification *)notification {
    SpotifyMediaItem *item = self.playbackState.item;
    if (item != self.item) {
        self.item = item;
        [self.coverView configureWithItem:item];
        self.titleLabel.text = item.title;
        self.infoControl.accessibilityLabel = [NSString stringWithFormat:@"展开正在播放，%@", item.title];
        UIColor *color = item.colors.lastObject ?: [SpotifyTheme surfaceHighlight];
        self.backgroundColor = [color colorWithAlphaComponent:0.95];
    }
    self.infoControl.isAccessibilityElement = YES;
    self.infoControl.accessibilityTraits = UIAccessibilityTraitButton;
    SpotifyPlaybackState *state = self.playbackState;
    NSString *artist = item.artistName.length ? item.artistName : item.subtitle;
    NSString *subtitle = state.isPreview && !state.isLoading && !state.playbackError && artist.length
        ? [NSString stringWithFormat:@"试听 · %@", artist] : (state.statusMessage ?: artist);
    if (![self.subtitleLabel.text isEqualToString:subtitle]) self.subtitleLabel.text = subtitle;
    self.infoControl.accessibilityValue = state.statusMessage;

    BOOL pause = state.isPlaying || state.isLoading;
    NSString *label = state.isLoading ? @"取消加载" : pause ? @"暂停" : state.playbackError ? @"重试播放" : @"播放";
    if (![self.playButton.accessibilityLabel isEqualToString:label]) {
        self.playButton.accessibilityLabel = label;
        [self.playButton setImage:[UIImage systemImageNamed:pause ? @"pause.fill" : @"play.fill"] forState:UIControlStateNormal];
    }
    self.playButton.enabled = item.identifier.length > 0;
    [self setNeedsLayout];
}

- (UIView *)transitionArtworkView {
    return self.coverView;
}

- (void)infoTapped {
    if (self.playbackState.item && self.openHandler) self.openHandler();
}

- (void)togglePlay {
    [self.playbackState togglePlaying];
}

@end

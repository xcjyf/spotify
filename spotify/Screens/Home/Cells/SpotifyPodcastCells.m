#import "SpotifyPodcastCells.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

static UILabel *Text(NSString *text, CGFloat size, BOOL bold) {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = bold ? [SpotifyTheme title:size] : [SpotifyTheme body:size];
    label.textColor = bold ? [SpotifyTheme textPrimary] : [SpotifyTheme textSecondary];
    return label;
}

static UIImageView *Artwork(void) {
    UIImageView *image = [[UIImageView alloc] init];
    image.contentMode = UIViewContentModeScaleAspectFill;
    image.clipsToBounds = YES;
    return image;
}

static UIImageView *Symbol(NSString *name, CGFloat size) {
    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:name withConfiguration:
                       [UIImageSymbolConfiguration configurationWithPointSize:size]]];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.tintColor = UIColor.whiteColor;
    return icon;
}

@interface SpotifyPodcastVideoCell ()
@property (nonatomic, strong) UIImageView *preview;
@property (nonatomic, strong) SpotifyCoverView *cover;
@property (nonatomic, strong) UILabel *title;
@property (nonatomic, strong) UILabel *subtitle;
@property (nonatomic, strong) UILabel *duration;
@property (nonatomic, strong) UIView *controls;
@end

@implementation SpotifyPodcastVideoCell
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupPreview];
        [self setupControls];
        [self setupInfo];
    }
    return self;
}

- (void)setupPreview {
    UILabel *heading = Text(@"你可能会喜欢的视频", 22, YES);
    heading.accessibilityTraits |= UIAccessibilityTraitHeader;
    [self.contentView addSubview:heading];
    [heading mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.contentView).offset(18);
        make.top.equalTo(self.contentView).offset(15);
    }];
    self.preview = Artwork();
    [self.contentView addSubview:self.preview];
    [self.preview mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.contentView);
        make.top.equalTo(self.contentView).offset(56);
        make.height.equalTo(self.preview.mas_width).multipliedBy(9.0 / 16.0);
    }];
    self.duration = Text(nil, 15, NO);
    self.duration.textColor = UIColor.whiteColor;
    UIView *badge = [[UIView alloc] init];
    badge.backgroundColor = [UIColor colorWithWhite:0 alpha:0.62];
    badge.layer.cornerRadius = 4;
    [self.preview addSubview:badge];
    [badge addSubview:self.duration];
    [badge mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.preview).offset(18);
        make.top.equalTo(self.preview).offset(14);
    }];
    [self.duration mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(badge).insets(UIEdgeInsetsMake(5, 7, 5, 7));
    }];
}

- (void)setupControls {
    self.controls = [[UIView alloc] init];
    [self.preview addSubview:self.controls];
    [self.controls mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(self.preview); }];
    UIImageView *add = Symbol(@"plus.circle", 27);
    UIImageView *mute = Symbol(@"speaker.slash.fill", 25);
    UIImageView *play = Symbol(@"play.fill", 17);
    play.contentMode = UIViewContentModeCenter;
    play.tintColor = UIColor.blackColor;
    play.backgroundColor = UIColor.whiteColor;
    play.layer.cornerRadius = 18;
    UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[add, mute, play]];
    buttons.axis = UILayoutConstraintAxisVertical;
    buttons.spacing = 18;
    buttons.alignment = UIStackViewAlignmentCenter;
    [self.controls addSubview:buttons];
    [play mas_makeConstraints:^(MASConstraintMaker *make) { make.width.height.mas_equalTo(36); }];
    [buttons mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.controls).offset(-14);
        make.bottom.equalTo(self.controls).offset(-14);
    }];
    UIView *track = [[UIView alloc] init];
    track.backgroundColor = [UIColor colorWithWhite:1 alpha:0.36];
    [self.controls addSubview:track];
    [track mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.bottom.equalTo(self.controls);
        make.height.mas_equalTo(3);
    }];
    UIView *dot = [[UIView alloc] init];
    dot.backgroundColor = [SpotifyTheme accent];
    dot.layer.cornerRadius = 6;
    [self.controls addSubview:dot];
    [dot mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.bottom.equalTo(self.controls);
        make.width.height.mas_equalTo(12);
    }];
}

- (void)setupInfo {
    self.cover = [[SpotifyCoverView alloc] init];
    self.cover.layer.cornerRadius = 3;
    [self.contentView addSubview:self.cover];
    [self.cover mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.contentView).offset(18);
        make.top.equalTo(self.preview.mas_bottom).offset(14);
        make.width.height.mas_equalTo(46);
    }];
    UIImageView *more = Symbol(@"ellipsis", 19);
    more.transform = CGAffineTransformMakeRotation(M_PI_2);
    more.tintColor = [SpotifyTheme textSecondary];
    [self.contentView addSubview:more];
    [more mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.contentView).offset(-18);
        make.centerY.equalTo(self.cover);
        make.width.height.mas_equalTo(27);
    }];
    self.title = Text(nil, 16, YES);
    self.subtitle = Text(nil, 15, NO);
    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[self.title, self.subtitle]];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 3;
    [self.contentView addSubview:labels];
    [labels mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.cover.mas_right).offset(10);
        make.right.equalTo(more.mas_left).offset(-6);
        make.centerY.equalTo(self.cover);
    }];
}

- (void)configureWithPreview:(NSString *)preview title:(NSString *)title
                    subtitle:(NSString *)subtitle duration:(NSString *)duration showsControls:(BOOL)showsControls {
    self.preview.image = [UIImage imageNamed:preview];
    [self.cover configureWithColors:@[[SpotifyTheme surfaceHighlight], [SpotifyTheme background]] symbol:@"mic.fill"];
    self.title.text = title;
    self.subtitle.text = subtitle;
    self.duration.text = duration;
    self.controls.hidden = !showsControls;
}
@end

@implementation SpotifyPodcastFollowingCell
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) [self setupCard];
    return self;
}

- (void)setupCard {
    UIView *card = self.contentView;
    card.backgroundColor = [UIColor colorWithWhite:0.125 alpha:1];
    card.layer.cornerRadius = 16;
    NSArray *symbols = @[@"waveform", @"mic.fill", @"headphones", @"waveform", @"mic.fill"];
    CGFloat offsets[] = {-71, 71, -44, 44, 0};
    CGFloat sizes[] = {62, 62, 70, 70, 82};
    for (NSInteger i = 0; i < symbols.count; i++) {
        SpotifyCoverView *cover = [[SpotifyCoverView alloc] init];
        [cover configureWithColors:@[[SpotifyTheme surfaceHighlight], [SpotifyTheme background]] symbol:symbols[i]];
        cover.layer.cornerRadius = 4;
        [card addSubview:cover];
        CGFloat offset = offsets[i], size = sizes[i];
        [cover mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerX.equalTo(card).offset(offset);
            make.centerY.equalTo(card.mas_top).offset(68);
            make.width.height.mas_equalTo(size);
        }];
    }
    UILabel *title = Text(@"你尚未关注任何播客", 22, YES);
    UILabel *message = Text(@"关注你最爱的播客，随时了解最新动态。", 15, NO);
    message.numberOfLines = 2;
    message.textAlignment = NSTextAlignmentCenter;
    [card addSubview:title];
    [card addSubview:message];
    [title mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(card);
        make.top.equalTo(card).offset(125);
    }];
    [message mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(card).offset(12); make.right.equalTo(card).offset(-12);
        make.top.equalTo(title.mas_bottom).offset(6);
    }];
    UIButton *browse = [UIButton buttonWithType:UIButtonTypeSystem];
    [browse setTitle:@"浏览播客" forState:UIControlStateNormal];
    [browse setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    browse.titleLabel.font = [SpotifyTheme title:15];
    browse.backgroundColor = UIColor.whiteColor;
    browse.layer.cornerRadius = 21;
    [browse addTarget:self action:@selector(browse) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:browse];
    [browse mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(card);
        make.width.mas_equalTo(100);
        make.height.mas_equalTo(42);
        make.bottom.equalTo(card).offset(-34);
    }];
}

- (void)browse {
    if (self.browseHandler) self.browseHandler();
}
@end
